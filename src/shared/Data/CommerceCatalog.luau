--!strict
-- 정하동 실존 검증 점포 기반 원화(₩) 상거래 카탈로그.
-- 점포 키는 RoadviewShops/VWorldBlocks 와 같은 키(도로명주소 또는 VWorld id)를 쓰므로
-- ShopRegistry.bind(district) 로 빌드된 모델의 blockId/name 속성과 그대로 맞는다.
--
-- 가격 근거:
-- - priceSource = "roadview_signboard": 로드뷰 간판·현수막에 적힌 금액을 직접 판독(강남6길 5 오리백숙 75,000 등).
--   이 경우 priceVerified = true.
-- - priceSource = "estimate": 로드뷰로 금액이 확인되지 않은 품목은 지역 표준 시세대를 따르고
--   priceVerified = false 로 둔다(Standing Orders 8번: 데이터 상태 정직 표기).
-- - 아르바이트(kind = "job") 임금은 2026년 안동 최저시급 수준의 추정치로, priceVerified = false.

local EconomyTypes = require(script.Parent.Parent.Economy.EconomyTypes)

export type ShopProduct = EconomyTypes.ShopProduct
export type ShopInfo = EconomyTypes.ShopInfo

-- ── 상품 정의 헬퍼 ─────────────────────────────────────────────────────────
-- verified 로드뷰 점포의 음식·물품은 실제 가격이 간판에 없는 경우가 대부분이라
-- 표준 시세대(estimate)를 기본으로 하고, 간판 판독 금액만 roadview_signboard 로 쓴다.

local function goods(
	productId: string,
	name: string,
	priceKrw: number,
	stock: number,
	unit: string,
	category: string,
	extra: {
		consumable: boolean?,
		toolName: string?,
		priceSource: string?,
		priceVerified: boolean?,
	}
): ShopProduct
	return {
		productId = productId,
		name = name,
		priceKrw = priceKrw,
		stock = stock,
		unit = unit,
		category = category,
		kind = "goods",
		priceSource = if extra.priceSource ~= nil then extra.priceSource :: any else "estimate",
		priceVerified = if extra.priceVerified ~= nil then extra.priceVerified else false,
		consumable = extra.consumable,
		toolName = extra.toolName,
	}
end

local function service(
	productId: string,
	name: string,
	priceKrw: number,
	stock: number,
	unit: string,
	category: string,
	priceSource: string?,
	priceVerified: boolean?
): ShopProduct
	return {
		productId = productId,
		name = name,
		priceKrw = priceKrw,
		stock = stock,
		unit = unit,
		category = category,
		kind = "service",
		priceSource = if priceSource ~= nil then priceSource :: any else "estimate",
		priceVerified = if priceVerified ~= nil then priceVerified else false,
	}
end

local function job(
	productId: string,
	name: string,
	wageKrw: number,
	shiftSeconds: number,
	stock: number,
	category: string
): ShopProduct
	return {
		productId = productId,
		name = name,
		priceKrw = 0, -- 지급품이 아니므로 0. 실제 수입은 wageKrw.
		stock = stock, -- 세션당 가능한 교대 횟수
		unit = "교대",
		category = category,
		kind = "job",
		priceSource = "estimate",
		priceVerified = false,
		wageKrw = wageKrw,
		shiftSeconds = shiftSeconds,
	}
end

-- ── 점포 카탈로그 ───────────────────────────────────────────────────────────
-- 키 규칙: Blocks 키(도로명주소) 또는 VWorldBlocks id. RoadviewShops 의 키와 동일하게.

local CATALOG: { [string]: EconomyTypes.ShopInfo } = {
	-- 편의점: 강남1길 95 (7-ELEVEN, 로드뷰 검증)
	["강남1길 95"] = {
		shopKey = "강남1길 95",
		displayName = "7-ELEVEN 강남1길 95점",
		address = "경북 안동시 강남1길 95",
		kindLabel = "편의점",
		verified = true,
		products = {
			goods("cu_water", "생수 500mL", 1000, 20, "개", "편의점", {
				consumable = true,
				toolName = "BottledWater",
			}),
			goods("cu_ramen", "컵라면", 1500, 12, "개", "편의점", {
				consumable = true,
				toolName = "CupRamen",
			}),
			goods("cu_triangle_gimbap", "삼각김밥", 1200, 10, "개", "편의점", {
				consumable = true,
				toolName = "TriangleGimbap",
			}),
			goods("cu_banana_milk", "바나나우유", 1700, 8, "개", "편의점", {
				consumable = true,
				toolName = "BananaMilk",
			}),
			goods("cu_notebook", "노트", 1000, 10, "권", "편의점", {
				toolName = "Notebook",
			}),
			goods("cu_pen", "볼펜", 800, 15, "자루", "편의점", {
				toolName = "Pen",
			}),
			goods("cu_ice_cream", "아이스크림", 1500, 10, "개", "편의점", {
				consumable = true,
				toolName = "IceCreamCone",
			}),
		},
	},

	-- 편의점: GS25 (vw-194-000001, 강남5길 40, 로드뷰 검증)
	["vw-194-000001"] = {
		shopKey = "vw-194-000001",
		displayName = "GS25 안동정하점",
		address = "경북 안동시 강남5길 40",
		kindLabel = "편의점",
		verified = true,
		products = {
			goods("gs_water", "생수 500mL", 1000, 20, "개", "편의점", {
				consumable = true,
				toolName = "BottledWater",
			}),
			goods("gs_lunchbox", "도시락", 5000, 6, "개", "편의점", {
				consumable = true,
				toolName = "Lunchbox",
			}),
			goods("gs_snack", "과자", 1500, 12, "봉지", "편의점", {
				consumable = true,
				toolName = "SnackBag",
			}),
			goods("gs_tissue", "휴지", 1200, 10, "팩", "편의점", {
				toolName = "TissuePack",
			}),
		},
	},

	-- 편의점: CU (vw-086-015317, 강남1길 123 부근, 로드뷰 검증)
	["vw-086-015317"] = {
		shopKey = "vw-086-015317",
		displayName = "CU 안동강남점",
		address = "경북 안동시 강남1길 123",
		kindLabel = "편의점",
		verified = true,
		products = {
			goods("cu2_water", "생수 500mL", 1000, 20, "개", "편의점", {
				consumable = true,
				toolName = "BottledWater",
			}),
			goods("cu2_energy_drink", "에너지음료", 2000, 10, "캔", "편의점", {
				consumable = true,
				toolName = "EnergyDrink",
			}),
			goods("cu2_hotbar", "핫바", 1000, 12, "개", "편의점", {
				consumable = true,
				toolName = "HotBar",
			}),
		},
	},

	-- 분식: 강남1길 88-21 (강남분식, 로드뷰 검증)
	["강남1길 88-21"] = {
		shopKey = "강남1길 88-21",
		displayName = "강남분식",
		address = "경북 안동시 강남1길 88-21",
		kindLabel = "분식",
		verified = true,
		products = {
			goods("sn_tteokbokki", "떡볶이", 4000, 15, "인분", "분식", {
				consumable = true,
				toolName = "TteokbokkiPlate",
			}),
			goods("sn_gimbap", "김밥", 3500, 12, "말이", "분식", {
				consumable = true,
				toolName = "GimbapPlate",
			}),
			goods("sn_ramen", "라면", 3500, 15, "그릇", "분식", {
				consumable = true,
				toolName = "RamenBowl",
			}),
			goods("sn_fried_dumpling", "튀김만두", 3000, 10, "4개", "분식", {
				consumable = true,
				toolName = "FriedDumplingCup",
			}),
			goods("sn_sundae", "순대", 4000, 8, "접시", "분식", {
				consumable = true,
				toolName = "SundaePlate",
			}),
		},
	},

	-- 치킨: 강남1길 96 (bhc CHICKEN 정하점, 로드뷰 검증)
	["강남1길 96"] = {
		shopKey = "강남1길 96",
		displayName = "bhc CHICKEN 정하점",
		address = "경북 안동시 강남1길 96",
		kindLabel = "치킨",
		verified = true,
		products = {
			goods("bhc_fried_chicken", "후라이드치킨", 20000, 6, "마리", "치킨", {
				consumable = true,
				toolName = "FriedChickenBox",
			}),
			goods("bhc_seasoned_chicken", "양념치킨", 21000, 6, "마리", "치킨", {
				consumable = true,
				toolName = "FriedChickenBox",
			}),
			goods(
				"bhc_chicken_combo",
				"치킨 세트(치킨+콜라)",
				24000,
				4,
				"세트",
				"치킨",
				{
					consumable = true,
					toolName = "FriedChickenBox",
				}
			),
		},
	},

	-- 카페: 강남7길 26 (Honey Bear 베이커리 카페, 로드뷰 검증)
	["vw-243-014313"] = {
		shopKey = "vw-243-014313",
		displayName = "허니베어 베이커리 카페",
		address = "경북 안동시 강남7길 26",
		kindLabel = "카페",
		verified = true,
		products = {
			goods("hb_americano", "아메리카노", 4500, 20, "잔", "카페", {
				consumable = true,
				toolName = "CoffeeCup",
			}),
			goods("hb_latte", "카페라떼", 5000, 18, "잔", "카페", {
				consumable = true,
				toolName = "CoffeeCup",
			}),
			goods("hb_bread", "식빵", 4000, 8, "개", "카페", {
				consumable = true,
				toolName = "BreadLoaf",
			}),
			goods("hb_croissant", "크루아상", 3500, 10, "개", "카페", {
				consumable = true,
				toolName = "CroissantPlate",
			}),
		},
	},

	-- 무인카페: 강남6길 35 (TeaTime COFFEE 무인카페, 로드뷰 검증)
	["vw-172-022068"] = {
		shopKey = "vw-172-022068",
		displayName = "TeaTime 무인카페",
		address = "경북 안동시 강남6길 35",
		kindLabel = "무인카페",
		verified = true,
		products = {
			goods(
				"tt_iced_americano",
				"아이스 아메리카노",
				2000,
				25,
				"잔",
				"무인카페",
				{
					consumable = true,
					toolName = "CoffeeCup",
				}
			),
			goods("tt_hot_americano", "핫 아메리카노", 2000, 25, "잔", "무인카페", {
				consumable = true,
				toolName = "CoffeeCup",
			}),
			goods("tt_cafe_latte", "카페라떼", 2500, 20, "잔", "무인카페", {
				consumable = true,
				toolName = "CoffeeCup",
			}),
		},
	},

	-- 카페: 충효로 4429 (CAFFE LATERRE, 로드뷰 검증)
	["vw-285-015851"] = {
		shopKey = "vw-285-015851",
		displayName = "카페라떼르",
		address = "경북 안동시 충효로 4429",
		kindLabel = "카페",
		verified = true,
		products = {
			goods("cl_americano", "아메리카노", 4500, 20, "잔", "카페", {
				consumable = true,
				toolName = "CoffeeCup",
			}),
			goods("cl_dessert", "디저트 케이크", 6000, 10, "조각", "카페", {
				consumable = true,
				toolName = "CakeSlice",
			}),
		},
	},

	-- 약국: 강남1길 69 (정하 우리약국, 로드뷰 검증. 1층 남쪽 코너)
	["강남1길 69"] = {
		shopKey = "강남1길 69",
		displayName = "정하 우리약국",
		address = "경북 안동시 강남1길 69",
		kindLabel = "약국",
		verified = true,
		products = {
			goods("ph_bandage", "밴드", 1500, 15, "팩", "약국", {
				toolName = "BandagePack",
			}),
			goods("ph_cold_medicine", "감기약", 6000, 10, "봉", "약국", {
				consumable = true,
			}),
			goods("ph_digestive", "소화제", 5000, 10, "봉", "약국", {
				consumable = true,
			}),
			goods("ph_disinfectant", "소독약", 4000, 8, "통", "약국", {
				toolName = "DisinfectantBottle",
			}),
		},
	},

	-- 의원: 강남미래의원 (강남1길 69 본관 1층, 로드뷰 검증. 소아과·이비인후과·내과·피부과)
	-- 같은 건물 안 약국과 별개 점포로 취급한다(약국 = 남쪽 코너 별관).
	["강남1길 69#clinic"] = {
		shopKey = "강남1길 69#clinic",
		displayName = "강남미래의원",
		address = "경북 안동시 강남1길 69",
		kindLabel = "의원",
		verified = true,
		products = {
			service(
				"cl_consult",
				"진료(대기 + 진료)",
				15000,
				5,
				"회",
				"의원",
				"estimate",
				false
			),
			service("cl_checkup", "건강검진", 30000, 3, "회", "의원", "estimate", false),
		},
	},

	-- 클리닉: 강남5길 53 본관 (피·외·한·원, 로드뷰 검증)
	-- 같은 주소의 별관(vw-203-048498, 오블라디 비스트로)과 id 로 분리.
	["vw-202-014815"] = {
		shopKey = "vw-202-014815",
		displayName = "피·외·한·원 클리닉",
		address = "경북 안동시 강남5길 53",
		kindLabel = "의원",
		verified = true,
		products = {
			service(
				"vwclinic_consult",
				"진료(대기 + 진료)",
				15000,
				5,
				"회",
				"의원",
				"estimate",
				false
			),
			service(
				"vwclinic_therapy",
				"물리치료",
				20000,
				4,
				"회",
				"의원",
				"estimate",
				false
			),
		},
	},

	-- 레스토랑: 강남5길 53 별관 (오블라디 BISTRO WINE & PASTA, 로드뷰 검증)
	["vw-203-048498"] = {
		shopKey = "vw-203-048498",
		displayName = "오블라디 비스트로",
		address = "경북 안동시 강남5길 53",
		kindLabel = "레스토랑",
		verified = true,
		products = {
			goods("ob_pasta", "파스타", 12000, 10, "그릇", "레스토랑", {
				consumable = true,
				toolName = "PastaPlate",
			}),
			goods("ob_pizza", "피자", 15000, 8, "판", "레스토랑", {
				consumable = true,
				toolName = "PizzaPlate",
			}),
			goods("ob_salad", "샐러드", 8000, 10, "그릇", "레스토랑", {
				consumable = true,
				toolName = "SaladBowl",
			}),
		},
	},

	-- 식당: 강남6길 5 (느티목식당. 현수막에 실제 가격 적힘 — 로드뷰 간판 판독)
	["강남6길 5"] = {
		shopKey = "강남6길 5",
		displayName = "느티목식당",
		address = "경북 안동시 강남6길 5",
		kindLabel = "식당",
		verified = true,
		products = {
			-- 로드뷰 현수막 판독: 오리백숙 75,000 / 김치찌개 12,000 / 두부찌개 12,000 / 정식(백반) 10,000
			goods("nt_duck_baeksuk", "오리백숙", 75000, 4, "기준", "식당", {
				priceSource = "roadview_signboard",
				priceVerified = true,
				consumable = true,
				toolName = "BaeksukPlate",
			}),
			goods("nt_kimchi_jjigae", "김치찌개", 12000, 10, "그릇", "식당", {
				priceSource = "roadview_signboard",
				priceVerified = true,
				consumable = true,
				toolName = "JjigaeBowl",
			}),
			goods("nt_dubu_jjigae", "두부찌개", 12000, 10, "그릇", "식당", {
				priceSource = "roadview_signboard",
				priceVerified = true,
				consumable = true,
				toolName = "JjigaeBowl",
			}),
			goods("nt_baekban", "정식(백반)", 10000, 12, "식", "식당", {
				priceSource = "roadview_signboard",
				priceVerified = true,
				consumable = true,
				toolName = "RiceSetPlate",
			}),
		},
	},

	-- 베트남 쌀국수: 강남7길 15-5 (월남선생. 간판에 쌀국수 3,900원 적힘 — 로드뷰 간판 판독)
	["강남7길 15-5"] = {
		shopKey = "강남7길 15-5",
		displayName = "월남선생 안동정하점",
		address = "경북 안동시 강남7길 15-5",
		kindLabel = "식당",
		verified = true,
		products = {
			goods("wm_phobatguksu", "쌀국수", 3900, 15, "그릇", "식당", {
				priceSource = "roadview_signboard",
				priceVerified = true,
				consumable = true,
				toolName = "NoodleBowl",
			}),
		},
	},

	-- 미용실: 강남1길 96 2층 (이지 미용실, 로드뷰 검증)
	-- 본 건물 치킨집과 층이 다른 점포지만 로드뷰 기록상 같은 키로 관리된다.
	["강남1길 96#salon"] = {
		shopKey = "강남1길 96#salon",
		displayName = "이지 미용실",
		address = "경북 안동시 강남1길 96",
		kindLabel = "미용실",
		verified = true,
		products = {
			service("ez_haircut", "커트", 15000, 5, "회", "미용실", "estimate", false),
			service("ez_perm", "파마", 60000, 3, "회", "미용실", "estimate", false),
			service("ez_dye", "염색", 40000, 3, "회", "미용실", "estimate", false),
		},
	},

	-- 미용실: 강남7길 11 (미용실 루미누아, 로드뷰 검증)
	["강남7길 11"] = {
		shopKey = "강남7길 11",
		displayName = "미용실 루미누아",
		address = "경북 안동시 강남7길 11",
		kindLabel = "미용실",
		verified = true,
		products = {
			service("lu_haircut", "커트", 15000, 5, "회", "미용실", "estimate", false),
			service("lu_perm", "파마", 60000, 3, "회", "미용실", "estimate", false),
			service("lu_headspa", "헤드스파", 30000, 4, "회", "미용실", "estimate", false),
		},
	},

	-- 학원: 강남1길 95 2층 (A+ 에이원영어, 로드뷰 검증)
	["강남1길 95#academy"] = {
		shopKey = "강남1길 95#academy",
		displayName = "A+ 에이원영어",
		address = "경북 안동시 강남1길 95",
		kindLabel = "학원",
		verified = true,
		products = {
			service(
				"aw_english_monthly",
				"영어 수강료(한 달)",
				150000,
				3,
				"개월",
				"학원",
				"estimate",
				false
			),
			service(
				"aw_trial_class",
				"체험 수업",
				10000,
				8,
				"회",
				"학원",
				"estimate",
				false
			),
		},
	},

	-- 학원: 강남7길 8 (김은영 영어, 로드뷰 검증)
	["강남7길 8"] = {
		shopKey = "강남7길 8",
		displayName = "김은영 영어학원",
		address = "경북 안동시 강남7길 8",
		kindLabel = "학원",
		verified = true,
		products = {
			service(
				"ke_english_monthly",
				"영어 수강료(한 달)",
				150000,
				3,
				"개월",
				"학원",
				"estimate",
				false
			),
			service(
				"ke_trial_class",
				"체험 수업",
				10000,
				8,
				"회",
				"학원",
				"estimate",
				false
			),
		},
	},

	-- 태권도: 강남1길 88-17 (정상태권도, 로드뷰 검증)
	["강남1길 88-17"] = {
		shopKey = "강남1길 88-17",
		displayName = "경희대석사 정상태권도",
		address = "경북 안동시 강남1길 88-17",
		kindLabel = "태권도",
		verified = true,
		products = {
			service(
				"tk_monthly",
				"태권도 수강료(한 달)",
				80000,
				3,
				"개월",
				"태권도",
				"estimate",
				false
			),
			service("tk_trial", "체험 수련", 8000, 8, "회", "태권도", "estimate", false),
		},
	},

	-- 공인중개사: 강남1길 55 (세종 공인중개사 사무소, 로드뷰 검증)
	["강남1길 55"] = {
		shopKey = "강남1길 55",
		displayName = "세종 공인중개사 사무소",
		address = "경북 안동시 강남1길 55",
		kindLabel = "공인중개사",
		verified = true,
		products = {
			service(
				"sj_consult",
				"매물 상담",
				10000,
				10,
				"회",
				"부동산",
				"estimate",
				false
			),
		},
	},

	-- 공인중개사: 강남5길 46 (엘리트 공인중개사, 로드뷰 검증)
	["강남5길 46"] = {
		shopKey = "강남5길 46",
		displayName = "엘리트 공인중개사",
		address = "경북 안동시 강남5길 46",
		kindLabel = "공인중개사",
		verified = true,
		products = {
			service(
				"el_consult",
				"매물 상담",
				10000,
				10,
				"회",
				"부동산",
				"estimate",
				false
			),
		},
	},

	-- 세탁소: 강남7길 7-6 (강남세탁소, 로드뷰 검증)
	["강남7길 7-6"] = {
		shopKey = "강남7길 7-6",
		displayName = "강남세탁소",
		address = "경북 안동시 강남7길 7-6",
		kindLabel = "세탁",
		verified = true,
		products = {
			service("kn_laundry", "셔츠 세탁", 4000, 15, "벌", "세탁", "estimate", false),
			service(
				"kn_dry_clean",
				"드라이클리닝(외투)",
				8000,
				10,
				"벌",
				"세탁",
				"estimate",
				false
			),
		},
	},

	-- 편의점 외 업종: 현진에버빌3차 연도 상가 (vw-324-015852, 로드뷰 검증)
	-- 같은 건물 안 7개 점포(라임 미용실 / 백양세탁소 / GAMJA 무인카페 / Dress shop 8月 /
	-- 빨간 떡보끼 / 안동 푸른한우 / 코사마트)를 대표 점포 단위로 나눈다.
	["vw-324-015852#cafe"] = {
		shopKey = "vw-324-015852#cafe",
		displayName = "감자 24시 무인카페",
		address = "현진에버빌3차 상가동 (강남6길)",
		kindLabel = "무인카페",
		verified = true,
		products = {
			goods(
				"gj_iced_americano",
				"아이스 아메리카노",
				2000,
				25,
				"잔",
				"무인카페",
				{
					consumable = true,
					toolName = "CoffeeCup",
				}
			),
			goods("gj_hot_latte", "핫 카페라떼", 2500, 20, "잔", "무인카페", {
				consumable = true,
				toolName = "CoffeeCup",
			}),
		},
	},
	["vw-324-015852#snack"] = {
		shopKey = "vw-324-015852#snack",
		displayName = "빨간 떡보끼",
		address = "현진에버빌3차 상가동 (강남6길)",
		kindLabel = "분식",
		verified = true,
		products = {
			goods("red_tteokbokki", "떡볶이", 4000, 15, "인분", "분식", {
				consumable = true,
				toolName = "TteokbokkiPlate",
			}),
			goods("red_fried_snack", "튀김 모둠", 3000, 12, "접시", "분식", {
				consumable = true,
				toolName = "FriedDumplingCup",
			}),
		},
	},
	["vw-324-015852#salon"] = {
		shopKey = "vw-324-015852#salon",
		displayName = "라임 미용실",
		address = "현진에버빌3차 상가동 (강남6길)",
		kindLabel = "미용실",
		verified = true,
		products = {
			service("lime_haircut", "커트", 13000, 5, "회", "미용실", "estimate", false),
			service("lime_perm", "파마", 55000, 3, "회", "미용실", "estimate", false),
		},
	},
	["vw-324-015852#laundry"] = {
		shopKey = "vw-324-015852#laundry",
		displayName = "백양세탁소",
		address = "현진에버빌3차 상가동 (강남6길)",
		kindLabel = "세탁",
		verified = true,
		products = {
			service("ba_laundry", "셔츠 세탁", 4000, 15, "벌", "세탁", "estimate", false),
			service(
				"ba_dry_clean",
				"드라이클리닝(외투)",
				8000,
				10,
				"벌",
				"세탁",
				"estimate",
				false
			),
		},
	},
	["vw-324-015852#boutique"] = {
		shopKey = "vw-324-015852#boutique",
		displayName = "드레스샵 8月",
		address = "현진에버빌3차 상가동 (강남6길)",
		kindLabel = "의류",
		verified = true,
		products = {
			goods("aug_tshirt", "반팔 티셔츠", 12000, 8, "벌", "의류", {
				toolName = "TshirtBox",
			}),
			goods("aug_dress", "원피스", 35000, 4, "벌", "의류", {
				toolName = "DressBox",
			}),
		},
	},

	-- 문구점: 강남7길 15-11 (빵꾸똥꾸문구야, 로드뷰 검증)
	["강남7길 15-11"] = {
		shopKey = "강남7길 15-11",
		displayName = "빵꾸똥꾸문구야",
		address = "경북 안동시 강남7길 15-11",
		kindLabel = "문구",
		verified = true,
		products = {
			goods("bb_colored_paper", "색종이", 500, 20, "팩", "문구", {
				toolName = "ColoredPaperPack",
			}),
			goods("bb_notebook", "노트", 1000, 15, "권", "문구", {
				toolName = "Notebook",
			}),
			goods("bb_pen", "볼펜", 800, 20, "자루", "문구", {
				toolName = "Pen",
			}),
			goods("bb_sticker", "스티커", 1000, 15, "팩", "문구", {
				toolName = "StickerPack",
			}),
			goods("bb_pencil_case", "필통", 5000, 8, "개", "문구", {
				toolName = "PencilCase",
			}),
		},
	},

	-- 업종별 아르바이트(kind = "job"): 실제 존재 점포에서 일하고 원화 급여를 받는다.
	-- wageKrw 는 2026년 안동 최저시급 기준 추정치이므로 priceVerified = false.
	["강남1길 95#job"] = {
		shopKey = "강남1길 95#job",
		displayName = "7-ELEVEN 강남1길 95점 (아르바이트)",
		address = "경북 안동시 강남1길 95",
		kindLabel = "알바",
		verified = true,
		products = {
			job(
				"cs_morning_shift",
				"편의점 아르바이트 (오전 교대)",
				10300,
				120,
				2,
				"알바"
			),
		},
	},
	["강남1길 88-21#job"] = {
		shopKey = "강남1길 88-21#job",
		displayName = "강남분식 (아르바이트)",
		address = "경북 안동시 강남1길 88-21",
		kindLabel = "알바",
		verified = true,
		products = {
			job(
				"sn_lunch_shift",
				"분식점 주방 아르바이트 (점심 교대)",
				10300,
				120,
				2,
				"알바"
			),
		},
	},
	["강남1길 96#job"] = {
		shopKey = "강남1길 96#job",
		displayName = "bhc CHICKEN 정하점 (아르바이트)",
		address = "경북 안동시 강남1길 96",
		kindLabel = "알바",
		verified = true,
		products = {
			job(
				"bhc_evening_shift",
				"치킨집 배달·포장 아르바이트 (저녁 교대)",
				11000,
				120,
				2,
				"알바"
			),
		},
	},
	["vw-243-014313#job"] = {
		shopKey = "vw-243-014313#job",
		displayName = "허니베어 베이커리 카페 (아르바이트)",
		address = "경북 안동시 강남7길 26",
		kindLabel = "알바",
		verified = true,
		products = {
			job(
				"hb_afternoon_shift",
				"카페 서빙·바리스타 아르바이트 (오후 교대)",
				10300,
				120,
				2,
				"알바"
			),
		},
	},
	["vw-324-015852#job"] = {
		shopKey = "vw-324-015852#job",
		displayName = "감자 24시 무인카페 (아르바이트)",
		address = "현진에버빌3차 상가동 (강남6길)",
		kindLabel = "알바",
		verified = true,
		products = {
			job(
				"gj_night_shift",
				"무인카페 청소·보충 아르바이트 (야간 교대)",
				10300,
				120,
				2,
				"알바"
			),
		},
	},
	["강남7길 15-11#job"] = {
		shopKey = "강남7길 15-11#job",
		displayName = "빵꾸똥꾸문구야 (아르바이트)",
		address = "경북 안동시 강남7길 15-11",
		kindLabel = "알바",
		verified = true,
		products = {
			job(
				"bb_afternoon_shift",
				"문구점 아르바이트 (오후 교대)",
				10300,
				120,
				2,
				"알바"
			),
		},
	},
	["강남7길 11#job"] = {
		shopKey = "강남7길 11#job",
		displayName = "미용실 루미누아 (아르바이트)",
		address = "경북 안동시 강남7길 11",
		kindLabel = "알바",
		verified = true,
		products = {
			job(
				"lu_assist_shift",
				"미용실 보조 아르바이트 (오후 교대)",
				10300,
				120,
				2,
				"알바"
			),
		},
	},
	["강남6길 5#job"] = {
		shopKey = "강남6길 5#job",
		displayName = "느티목식당 (아르바이트)",
		address = "경북 안동시 강남6길 5",
		kindLabel = "알바",
		verified = true,
		products = {
			job(
				"nt_kitchen_shift",
				"식당 주방 아르바이트 (저녁 교대)",
				11000,
				120,
				2,
				"알바"
			),
		},
	},
}

-- ── 조회·검증 API ──────────────────────────────────────────────────────────

local Catalog = {}

-- shopKey 로 점포 하나를 반환한다. 없으면 nil.
function Catalog.getShop(shopKey: string): EconomyTypes.ShopInfo?
	return CATALOG[shopKey]
end

-- 업종 표시(kindLabel)로 점포 목록을 반환한다.
function Catalog.getShopByKind(kind: string): { EconomyTypes.ShopInfo }
	local out: { EconomyTypes.ShopInfo } = {}
	for _, shop in CATALOG do
		if shop.kindLabel == kind then
			table.insert(out, shop)
		end
	end
	table.sort(out, function(a, b)
		return a.shopKey < b.shopKey
	end)
	return out
end

-- 점포 안에서 상품 하나를 찾는다. 점포 또는 상품이 없으면 nil.
function Catalog.getProduct(
	shopKey: string,
	productId: string
): (EconomyTypes.ShopProduct?, EconomyTypes.ShopInfo?)
	local shop = CATALOG[shopKey]
	if not shop then
		return nil, nil
	end
	for _, product in shop.products do
		if product.productId == productId then
			return product, shop
		end
	end
	return nil, shop
end

-- 모든 점포를 shopKey 순으로 정렬해 반환한다.
function Catalog.listShops(): { EconomyTypes.ShopInfo }
	local out: { EconomyTypes.ShopInfo } = {}
	for _, shop in CATALOG do
		table.insert(out, shop)
	end
	table.sort(out, function(a, b)
		return a.shopKey < b.shopKey
	end)
	return out
end

-- 카탈로그 무결성 검증. 이상이 있으면 문자열 목록을, 정상이면 빈 목록을 반환한다.
function Catalog.validate(): { string }
	local problems: { string } = {}
	local seenKeys: { [string]: boolean } = {}

	for shopKey, shop in CATALOG do
		if shop.shopKey ~= shopKey then
			table.insert(
				problems,
				string.format("shop key mismatch: %s vs %s", shopKey, tostring(shop.shopKey))
			)
		end
		if seenKeys[shopKey] then
			table.insert(problems, string.format("duplicate shopKey: %s", shopKey))
		end
		seenKeys[shopKey] = true

		if #shop.products == 0 then
			table.insert(problems, string.format("%s: no products", shopKey))
		end

		local seenProducts: { [string]: boolean } = {}
		for _, product in shop.products do
			local id = product.productId
			if seenProducts[id] then
				table.insert(problems, string.format("%s: duplicate productId %s", shopKey, id))
			end
			seenProducts[id] = true

			if product.kind == "job" then
				if product.wageKrw == nil or product.wageKrw <= 0 then
					table.insert(
						problems,
						string.format("%s/%s: job wage must be positive", shopKey, id)
					)
				end
				if product.shiftSeconds == nil or product.shiftSeconds <= 0 then
					table.insert(
						problems,
						string.format("%s/%s: job shift must be positive", shopKey, id)
					)
				end
				if product.priceKrw ~= 0 then
					table.insert(
						problems,
						string.format("%s/%s: job priceKrw must be 0", shopKey, id)
					)
				end
			else
				if product.priceKrw <= 0 then
					table.insert(
						problems,
						string.format("%s/%s: price must be positive", shopKey, id)
					)
				end
				if product.stock < 0 then
					table.insert(problems, string.format("%s/%s: negative stock", shopKey, id))
				end
				if product.unit == nil or product.unit == "" then
					table.insert(problems, string.format("%s/%s: missing unit", shopKey, id))
				end
				if product.category == nil or product.category == "" then
					table.insert(problems, string.format("%s/%s: missing category", shopKey, id))
				end
				if product.priceSource == nil or product.priceSource == "" then
					table.insert(problems, string.format("%s/%s: missing priceSource", shopKey, id))
				end
				if product.priceVerified == nil then
					table.insert(
						problems,
						string.format("%s/%s: missing priceVerified", shopKey, id)
					)
				end
			end
		end
	end

	return problems
end

return Catalog
