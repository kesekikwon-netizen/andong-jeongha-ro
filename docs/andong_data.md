# 안동 원도심·강남동 확장 데이터 (Andong)

작성: 2026-12-16 · 생성기: `scripts/andong_fetch.py` + `scripts/andong_build.py` · 모든 레코드 `verified = false` (STANDING_ORDERS 8조)

## 1. 출처와 라이선스

| 데이터 | 출처 | 라이선스 / 표기 |
|---|---|---|
| 건물 외곽선·층수·주소·건물명·법정동 | VWorld DATA API `LT_C_SPBD` (국가공간정보포털) | 공공누리 / VWorld 이용약관. 출처 "VWorld(국토교통부)" 표기 |
| 도로·보행로·철도·교량·하천·토지이용·POI·수목, 건물 용도/POI 보강 | OpenStreetMap API 0.6 (`/map` 타일 + `/relation/{id}/full`) | **© OpenStreetMap contributors, ODbL 1.0** — https://www.openstreetmap.org/copyright |

ODbL 조건: 게임 크레딧/설명란에 "지도 데이터 © OpenStreetMap contributors (ODbL)"를 표기한다. 이 데이터로 만든 파생 DB(Andong/*.luau)를 공개 배포하면 같은 ODbL로 공개해야 한다(게임 화면 자체는 "Produced Work"라 표기만 필요).

- VWorld 키: `scripts/vworld_import.py`에 있던 키를 2026-12-16에 1회 재시도 → **정상(OK) 응답**. 10월 23일의 INCORRECT_KEY 문제는 현재 해소된 상태(STANDING_ORDERS 9조 갱신 필요 — 메인 판단). 환경변수 `VWORLD_KEY`로 덮어쓸 수 있다.
- Overpass API(overpass-api.de 및 미러)는 이날 응답 없음/오류 → OSM 공식 API `/map` 타일 호출로 대체(같은 ODbL 데이터).

## 2. 범위와 좌표계

- 수집 bbox (WGS84): **경도 128.712 – 128.748, 위도 36.540 – 36.580** (약 3.2 km × 4.4 km ≈ 14 km²)
- 로컬 bbox (미터): X −1723 … +1497, Z −3341 … +1081
- 코어 제외 범위: 기존 `VWorldBlocks.luau` 수집 범위(128.7270–128.7370, 36.5460–36.5530 = X −381…513, Z −356…418). 이 안 건물(426개)은 이미 있으므로 **새 데이터에서 제외**. 코어 안 도로는 `Roads/CoreOverlap.luau`로 분리(기본 배선 금지, 대조용).
- 변환: `vworld_import.py`의 `to_meters`와 **완전히 동일** — 원점 = Config.OriginLatLon (36.549777, 128.731262) = 로컬 (0,0) (서측 기준 원점; 동측 정문은 X=+104.8, Z=+4.7), `x = (lon−lon0)·111320·cos(lat0)`, `z = (lat0−lat)·110540`, **격자 회전 없음**. +X=동, +Z=남, 미터 (스터드 = ×3.5714).
  - +6.5°는 `Streets.luau` 수작업 도로 상자 정렬용 회전이고, VWorldBlocks·RoadNetwork 좌표 자체에는 적용되어 있지 않다. 새 데이터도 적용하지 않았다.
  - 검증: 코어 안 VWorld 건물을 같은 코드로 다시 변환해 기존 VWorldBlocks와 주소명으로 맞춘 결과 487쌍, **중앙값 오차 0.05 m**.
  - 참고: `.opencode/skills/map-data-pipeline`의 "운동장 중앙 원점·1 m=3 studs" 기술은 현재 Config(3.5714, 서측 기준 원점)와 다르다(스킬 문서가 오래됨).
- `rotationY`: 최소외접사각형 긴 변 각도 ang(+X→+Z) 의 부호 반대, ±2° 미만은 0. Builder.applyRotation 규약 그대로.

## 3. 파일 구성 (모두 신규, `src/shared/Data/Andong/`)

```
Andong/
  Buildings/init.luau        색인: chunks{module,dong,district,priority,count}, load(name), loadDistrict(district)
  Buildings/<법정동>.luau     34개 청크 (예: Nambu=남부동, Unheung=운흥동, Jeongha=정하동 …)
  Roads/init.luau            색인: chunks{module,count,wireByDefault}, load(name)
  Roads/{Gangnam,Wondoshim,Downtown,Outer,Bridges}.luau   차도 (RoadNetwork Road 스키마)
  Roads/CoreOverlap.luau     코어 범위 안 OSM 도로 — 배선 금지, 대조용
  Roads/Paths.luau           보행로·계단·자전거길·보행자도로 (아스팔트 키트 금지)
  Roads/Railways.luau        철도 (옛 중앙선 폐선 kind="abandoned")
  Landuse/init.luau + {Gangnam,Wondoshim,Downtown,Outer}.luau
  Water.luau                 { areas = 수면 폴리곤, lines = 하천 중심선 }
  Landmarks.luau             { places = 핵심 랜드마크·교량·POI, trees, treeRows }
```
합계 51개 파일, 약 6.7 MB. 가장 큰 청크 Taehwa(태화동) 0.83 MB. 전부 `luau-compile` 통과, 샘플은 `luau-analyze --!strict` 경고 0.
청크 이름은 ASCII(로마자 법정동)로 Windows/Rojo 경로 문제를 피했다.

## 4. 스키마

### 4.1 건물 (Buildings/<청크>.luau) — VWorldBlocks 와 같은 레코드 + 최상위 추가 필드
```lua
{ id = "ad-namb-0001-xxxxxx", name = "음식의길 7", kind = "shophouse" | "apartment",
  verified = false, source = "vworld", rotationY = -84.2,
  params = {                                   -- ← 기존 Builder/키트가 읽는 부분 (VWorldBlocks 와 동일)
    -- shophouse: offsetX, offsetZ, width, depth, floors(1~5로 잘림), floorHeight=3.4, columns, facing="south", signText
    -- apartment: offsetX, offsetZ, width, depth, floors, floorHeight=3.0, unitsPerFloor, number, palette="gray"
  },
  -- 추가 필드 (키트는 무시, 고도화 단계에서 사용)
  dong = "남부동", district = "Wondoshim", priority = 1,
  address = "음식의길 7", floorsActual = 3, levelsSource = "vworld" | "osm" | "estimate:…",
  area = 112.4,                    -- 실제 외곽선 면적 m²
  use = "retail" | nil,            -- OSM building 태그(일치 시)
  osmId = 123 | nil, pois = { "가게명", … } | nil, poiTypes = { "cafe", … } | nil,
  footprint = { { x, z }, … },     -- 실제 외곽선(0.3 m 단순화, 닫힘점 생략)
}
```
- kind 규칙: 층수 ≥ 6 또는 면적 ≥ 900 m² 또는 (공동주택명 + 4층 이상) → apartment, 나머지 shophouse. (기존은 ≥8층; 6~7층 상가가 5층으로 잘리지 않도록 낮춤)
- signText: 건물 안에 들어간 OSM 상호 POI → VWorld 건물명 → OSM 건물명 → `""`. **번지수나 임의 상호를 간판에 넣지 않는다**(가짜 간판 문제). 빈 문자열일 때 Shophouse.resolveShopSign 이 기본값 "상가"를 쓰지 않도록 통합 시 확인 필요.
- 25 m² 미만(창고·부속) 1,747동 제외 — vworld_import.py 와 같은 기준.

### 4.2 도로 (Roads/*.luau) — RoadNetwork.Road 확장
```lua
type Road = { name: string, width: number, verified: boolean, points: { { number } },   -- RoadNetwork 와 동일
  class: string?, lanes: number?, oneway: boolean?, bridge: boolean?, bridgeName: string?, tunnel: boolean?,
  layer: number?, surface: string?, widthSource: string?, osmId: number?, inCore: boolean?, dong: string? }
```
- width(차도 폭) = OSM width → lanes×3.25 → 등급 기본값(trunk 14, primary 12, secondary 10, tertiary 8, unclassified/residential 6, living_street 4.5, service 4, track 3, *_link 6).
- bbox 경계에서 잘리고 Douglas–Peucker 0.5 m 단순화. 교량(bridge=true)은 Bridges 청크로 분리 — 지면 아스팔트가 아니라 상판+교각 키트로 깔아야 한다.

### 4.3 토지이용 (Landuse/*.luau)
`{ kind = "leisure=park" | "landuse=residential" | "amenity=parking" | "natural=wood" …, name, verified, area, polygon = {{x,z}…}, holes = {{{x,z}…}…}?, closedSource, osmId = "w…"|"r…", dong }`

### 4.4 수역 (Water.luau)
`areas = { { kind = "water", name = "낙동강"|"반변천"|…, polygon, holes, area, closedSource, osmId } }`, `lines = { { kind = "waterway=river|stream", name, width?, points, osmId } }`. 멀티폴리곤은 relation/full 로 전체를 받아 고리를 잇고 bbox 로 자름.

### 4.5 랜드마크 (Landmarks.luau)
`places`: `{ name, category = "key"|"bridge"|<POI 종류>, x, z, verified, osmName, osmId, note, dong, priority, length?, class? }` · `trees`: `{ x, z, species, verified, osmId }` · `treeRows`: `{ points, spacing, verified, osmId }`

## 5. 커버리지 통계 (2026-12-16 수집)

| 항목 | 수 |
|---|---|
| VWorld 건물 원본(중복 제거) | 12,908 |
| → 신규 건물 레코드 | **10,681** (shophouse 10,456 / apartment 225) |
| 제외: 코어 중복 426 · 25 m² 미만 1,747 · bbox 밖 54 | |
| 층수 출처 | VWorld 10,671 (99.9 %) · 추정 10 · OSM building:levels 0 (OSM 전체 17동뿐) |
| 6층 이상 건물 | 82 |
| OSM 건물 태그 일치 / 상호 POI 포함 건물 | 470 / 153 |
| 차도 구간 | **712** (Gangnam 81, Wondoshim 127, Downtown 159, Outer 325, Bridges 20) + 코어 대조 39 |
| 보행로 / 철도 구간 | 98 / 34 (옛 중앙선 폐선) |
| 도로 총연장(차도+보행) | 약 176 km (residential 64 km, tertiary 41 km, service 19 km, cycleway 19 km, trunk 5.6 km …) |
| 토지이용 면 | 274 (Gangnam 110, Outer 67, Downtown 58, Wondoshim 39) |
| 수면 폴리곤 / 하천선 | 4 (낙동강 3, 반변천 등) ≈ 1.29 km² / 5 |
| 핵심 랜드마크 | 8/8 위치 확보 · 교량 9 · 일반 POI 317 |
| 가로수 | 단목 1 · 가로수열 1 (사실상 없음) |

교량(OSM bridge:name): **영가대교**(강남↔원도심, 624 m, 학교에서 가장 가까운 연결), **영호대교**(555 m, 서쪽), 안동교(보행·자전거, 584 m), 법흥교, 낙천교, 천리고가교, 정상IC교, 남순환로 교량, 하상보호공(자전거길).

## 6. 데이터 공백 (gap)

1. **"안동대교"는 OSM에 그 이름의 교량이 없다.** 강남동↔시내 연결은 영가대교·영호대교(+보행 안동교)로 확보. 영인님이 말한 다리가 어느 것인지 확인 필요.
2. **문화의거리**: OSM에 이름 붙은 피처 없음. 위치(웅부공원 남쪽 남부동·삼산동 일대 보행가)를 로드뷰로 확정해야 함. 구시장은 공영주차장 위치로 근사.
3. **높이**: 층수만 있고 건물 높이·지붕 형태·외장 재질·색은 없음 → 로드뷰 관찰 필요. 지형 고도(DEM) 없음(원도심은 평지지만 영남산·법흥동 쪽 경사 미반영).
4. **도로 폭·차로 수**: OSM lanes/width 거의 없음 → 대부분 등급 기본값. 보도·연석·횡단보도·신호등·전선 정보 없음.
5. **가로수·조경**: OSM 수목 데이터가 사실상 없음 → 로드뷰 관찰 또는 규칙 배치 필요.
6. **상호/간판**: OSM POI 317개(오래된 것 포함, 미검증). 나머지 건물은 간판 정보 없음 — 임의 생성 금지.
7. OSM 골목 커버리지가 현실보다 적을 수 있음(특히 태화·안기·옥야동 주거 골목).
8. VWorld 층수 0(미기재) 10동만 추정치 — 방법은 7절.

## 7. 층수 추정 방법 (VWorld gro_flo_co 가 0/누락일 때)

1. 건물 외곽선 안에 OSM 건물 중심점이 있고 `building:levels`가 정수 → 그 값 (levelsSource="osm")
2. 없으면 OSM `building` 용도별 기본값: apartments 15, hotel 6, hospital 5, dormitory 5, office 4, school 4, commercial 3, retail 2, residential 2, church 2, house/detached/industrial/warehouse/shed/garage/temple/station 1
3. 그래도 없으면 면적: ≥500 m² → 3, ≥150 → 2, ≥60 → 2, 그 외 1 (vworld_import.py 규칙 확장)
levelsSource = "estimate:…"에 근거가 남는다.

## 8. 구역 목록과 우선순위 (제안)

| 우선 | 구역(district) | 법정동 청크 | 건물 | 이유 |
|---|---|---|---|---|
| 1 | Gangnam | 정하동 381 · 정상동 268 | 649 | 코어(강남초) 바로 바깥, 기존 품질 기준 확장 |
| 1 | Wondoshim | 운흥동 312 (옛 안동역) · 법상동 361 (안동교회) · 남문동 188 · 삼산동 133 · 대석동 121 · 서부동 106 · 동부동 93 (웅부공원·음식의길) · 남부동 86 · 목성동 78 | 1,478 | 원도심 핵심: 문화의거리·음식의거리·구시장·웅부공원·옛 역 |
| 1 | Downtown(시장) | 옥야동 601 (중앙신시장·수산시장) | 601 | 신시장 |
| 1 | Bridges | 영가대교·영호대교·안동교 + 강변 | 20 구간 | 강남↔시내 연결 동선 |
| 2 | Wondoshim 외곽 | 신세동 248 · 북문동 116 · 동문동 115 | 479 | |
| 2 | Downtown | 신안동 416 · 안흥동 392 · 법흥동 299(임청각) · 옥정동 217 · 화성동 211 · 운안동 186 · 명륜동 168 · 율세동 153 · 천리동 139 | 2,181 | 원도심 둘레 |
| 2 | Gangnam | 수상동 183 | 183 | |
| 3 | Outer | 태화동 1,438 · 평화동 860 · 안기동 819 · 용상동 667 · 당북동 494 · 금곡동 400 · 광석동 219 · 안막동 194 · 상아동 19 | 5,110 | 원경(배경) |

권장 장면 순서(waypoint): 영가대교 남단 → 영가대교 → 옛 안동역 광장 → 음식의길 → 웅부공원 → 문화의거리 → 구시장 → 신시장 → 안동교회 → 영호대교.

## 9. 파트 예산 · 스트리밍 계획 (제안)

기준: 기존 코어 406동 ≈ 6.5만 파트(동당 ≈ 160). 신규 10,681동을 같은 방식으로 지으면 170만 파트 → 불가. 3단계 LOD로 나눈다.

| 등급 | 대상 | 동당 파트 | 동 수(대략) | 파트 |
|---|---|---|---|---|
| A 상세 | 우선 1 구역의 **대로·핵심 거리 전면** 건물 (랜드마크 반경 150 m, 도로에 면한 건물) | ≤ 120 | ~800 | ~9.6만 |
| B 중간 | 우선 1 나머지 + 우선 2 | ≤ 20 (몸체·지붕·창 띠·간판 1) | ~3,900 | ~7.8만 |
| C 원경 | 우선 3 (Outer) | 1–2 (footprint 압출 또는 블록 단위 병합 MeshPart) | ~5,100 | ~0.8만 |
| 도로·보도·교량·수면 | 전 구역 | | 712 구간 | ~1.5만 |
| 코어(기존 + 디테일 상향) | | | 406 | 12–18만 |
| **합계 목표** | | | | **≈ 35–40만 파트** |

- Workspace.Andong.Districts.<district>.<법정동> 폴더(city-map-organization 스킬 구조). 건물 Model 은 `ModelStreamingMode = Atomic`, 원경 C 등급은 `Persistent` 대신 병합 메시로 1–2개.
- StreamingEnabled: TargetRadius ≈ 1,024 스터드(≈ 290 m), MinRadius ≈ 256 스터드. 원도심 반대편은 C 등급 실루엣만 보이게.
- 서버 빌드는 구역 단위 순차(`Buildings.loadDistrict`) + 프레임마다 yield, 구역 폴더에 Attribute(partCount, builtAt) 기록.
- 반복 요소(창틀·난간·가로등·간판틀)는 템플릿 Clone, 재질은 구역 공통.
- 낙동강 수면은 Terrain Water(폴리곤을 래스터로 FillBlock) 또는 반투명 판 몇 장 — 파트 1,000개 이내.
- 교량은 `layer` 값으로 상판 높이(약 8–12 m) 올림, 교각 30–40 m 간격.

## 10. 재현 방법

```
py -3 scripts/andong_fetch.py fetch    # data/andong_raw/ 캐시 생성 (VWorld 42 타일, OSM 16 타일 + 멀티폴리곤 11개)
py -3 scripts/andong_fetch.py build    # src/shared/Data/Andong/** 재생성 + data/andong_stats.json
```
표준 라이브러리만 사용. 원본 캐시가 있으면 재다운로드하지 않는다. 범위 변경은 andong_fetch.py 의 LAT/LON 상수, 구역·우선순위는 andong_build.py 의 DONG 표.
