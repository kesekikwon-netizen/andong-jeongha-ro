# 통합 메모 (통합자 → 워커) — 2026-12-16

통합자는 워커 파일을 고치지 않는다(상시 지침 13). 아래는 워커가 반영할 요청/불일치.

## Streetscape (src/shared/Build/Streetscape)
- 배선: Builder.build() 에서 ExteriorPbr.apply · SignSurface.fixModelSigns 뒤 `Streetscape.build(folder, { seed = 20261216, lampsOnPoles = true })`.
  RoadNet.placeLights 는 끔(보안등 중복). 이어서 `ExteriorPbr.applyRoles(folder)` 가 Role 별 MaterialVariant 를 입힘
  (SidewalkPaving/Curb/AsphaltPatch/WallBrick 등, 색·투명도는 유지).
- 클라이언트: init.client.luau 에서 `LodCuller.start({ nearM = 120, midM = 260 })`.
- Studio 확인(2026-12-16 p2_signs 캡처): 정지 표지 역삼각형 방향 정상(꼭짓점 아래), 표지 앞면은 골목 진입 차량 쪽. OK.
- 요청 1: `Util.luau:384` 표지 글꼴이 `Enum.Font.GothamBold` → 한글 글꼴로 바꿔 주세요(통합자는 Geometry.sign 을 한글 글꼴로 바꿈).
- 요청 2 (로드뷰 Session 3, 2026-03): 학교 남측 동서 도로(로컬 z≈95~110m, 노면 글자 '강남5길')에
  황색 중앙선 + '강남5길' 노면 글자, 적색 연석 도색(주정차 금지), 회색/적색 보도, 서단 남측 공원 경계의 흰색 판다 컷아웃 난간.
  ※ VWorld 주소상 '강남5길' 은 학교 북측(z≈-60~-120m). 도로명 판독/체계 확인 필요(data/observations/..._matches.json road_name_conflict).
- 요청 3: 학교 둘레(schoolStreets=false) 구간은 생성되지 않음 → 정문·상가 장면(02_shops)에는 Streetscape 변화가 거의 없다.
  학교 둘레의 기존 Street/StreetFurniture 와 겹치지 않는 범위(전선·맨홀·노후화)만이라도 켜는 옵션이 있으면 좋겠습니다.

## 외관 키트 (src/shared/Build/Kits)
- 배선: `Build/Details/KitFacade.luau`(통합자). 상가주택 앞·뒤·옆 상층 창 → WindowKit.grid, 옆 벽이 이웃과 1m 안에 붙으면
  FacadeTrim.partyWall(+ 그 면 간판·1층 유리 제거), 4.5m 안에 이웃이 있는 옆·뒷면은 간판 제거, 평지붕 RooftopEquipment.scatter,
  아파트 남측 → BalconyKit.stack(expanded, acLouver=alternate). 예산: 상가 near 320 / mid 70, 아파트 near 160 / mid 60.
- ExteriorPbr: Role 속성 파트는 색·재질을 덮어쓰지 않는다.
- 불일치 없음(API 문서대로 동작). storefront/floorBands/cornice 는 Shophouse 기존 부재(Storefront_*, CorniceTrim, FloorBand)와
  겹쳐서 아직 쓰지 않음.

## 간판
- 미검증 건물: 빈 간판판(`blankSign` 속성, 글자 GUI 없음). 랜덤 업종명·주소·"상가" 대체 금지(Shophouse.resolveShopSign).
- 미검증 세로간판·2층 띠간판·옥상 간판은 만들지 않음.


## 2026-12-17 Stage 1 기초 기하 게이트 (통합 담당)

- 한글 글꼴: Roblox 에는 `NotoSansKR.json` 이 없다. 동작 확인된 패밀리 = `rbxasset://fonts/families/NotoSansCJKFallback.json` (JSON 이름 "NotoSansCJK Fallback", Regular 400 만, rbxassetid://123924484074402, Studio content version-9b2d1d8c74404035). `Geometry.KOREAN_FONT`, `Theme.FONT`, Builder 가 `Streetscape.Util.KOREAN_FONT_FAMILY` 도 이 값으로 덮어쓴다 (Streetscape 기본값 NotoSansKR.json 은 로드 실패 → 워커 쪽 기본값 교체 요청).
- `Build/Roads/StreetTopology.luau` (신규): 학교 둘레 Street 구간 이음매 스냅(같은 축, 단차 ≤1.6m → 긴 쪽 중심선·폭으로 통일: Gangnam6GilEast→Gangnam6Gil, Gangnam7Gil→SchoolSouth, 최대 0.94m), 교차로 절단 cuts(주도로 보도가 모서리 차지, 부도로 보도는 주도로 보도 바깥선에서 끝, 중앙선은 관통 교차로·부도로 진입부에서 끊음), RoadNet 옆길 입구 절단, 교차로 상자 안 횡단보도 밖으로 이동(5개).
- `Kits/Street.luau`: 보도·연석·길가장자리선·중앙선을 cuts 구간 기준으로 생성. 정지선을 우측통행 진입 쪽(횡단보도 앞 2m)으로 고침(이전엔 진출 쪽 반폭에 있었음).
- `Kits/RoadNet.luau`: 교차로(다른 도로 꼭짓점·중심선 교차)에서 황색·백색 차선 끊음. Street 끝 10m 안에서 같은 방향으로 이어지는 도로는 끝점을 Street 끝 중심에 맞추고 폭을 Street 폭으로 통일(11곳). ※ Streetscape RoadIndex 는 원래 RoadNetwork 좌표를 쓰므로 그 끝 토막 보도와 최대 수 m 어긋날 수 있음 → 워커: RoadIndex 가 Builder 의 통일된 끝점/폭을 받도록 요청.
- `Details/StreetscapeDetail.luau`: cuts 구간·구간 끝 밖 부속 생략. 가로수 보호대 끔(직각 판 크기 축이 뒤바뀌어 연석 위 차도 가장자리로 회색 막대가 튀어나왔고, 나무 없는 빈 가드였음).
- `Build/QA/GeometryAudit.luau` (신규, 빌드 끝에 실행, District 속성 audit_* 와 로그):
  - trimWalks: 교차로·옆길 입구를 가로지르는 보도·연석(Street·Streetscape 공통)을 0.5m 표본으로 잘라냄.
  - trimLines: 횡단보도 위·다른 도로 교차로 상자 위 차선을 잘라냄.
  - clearRoadway: 차도 위 기둥·표지 제거(월드 축 높이 기준이라 원통 기둥도 잡음).
  - 지표: walkCrossingRoad, sidewalkOnRoad(정보: 도로 끝 과주행 포함), poleInRoad, seamGaps, lineThroughJunction.
- 조명: EnvironmentSpecularScale 0.95→0.5, EnvironmentDiffuseScale 1→0.45, 낮 OutdoorAmbient 중립화. MaterialLibrary 는 금속 지붕 외 metalness 맵 제거. (그늘 속 흰 노면표시·연석 옆면이 하늘빛 청록으로 뜨던 원인)
- scripts/studio_sync.py: `폴더/init.luau` 를 폴더 이름 ModuleScript 로 보냄(이전엔 "init" 자식 모듈을 만들어 Streetscape v2 가 실제로 안 돌았음).
- Streetscape v2 (워커 c2c8b3b) 통합, `schoolStreets = "overlay"`.

### 마지막 빌드 감사 수치 (2026-12-17 05:4x KST)
walkCrossingRoad=2, sidewalkOnRoad(info)=304, poleInRoad=0 (정리 23), seamGaps=0, lineThroughJunction=0, walksTrimmed=51 (82m), linesTrimmed=64 (301m), Streetscape audit inRoad=6 → auditFix 로 30파트 제거. 총 BasePart 93,710.

## 2026-12-25 로드뷰 2026-03 대조 패스 (SchoolWest → SchoolNorth)

- `SchoolWest`: 로드뷰 12개 연속 노드의 경로에 맞춰 `rotationY 6.5→6.37`, `x -11.3→-7.38`(RMS 0.21m).
  중앙선 제거, 노란 가장자리선, 붉은 어린이보호구역 포장 + 회녹색 중앙 띠,
  양측 은색 보호난간(기둥 96), 서측 학교 펜스를 흰 피켓(355개)으로 교체.
  상세: `docs/roadview-schoolwest-studio-pass-2026-12-25.md`.
- `SchoolNorth`(강남5길): 로드뷰 31개 노드가 기존 중심선 남쪽 3.77m — 폭 9→15m의 4차로 우측 차로 중심과 일치.
  `width=15.0`, `laneDashes=true`, `Block tree-road-n01..n03`을 새 보도로 +3.0m 이동.
  남은 것: 붉은 학교보호구역 노면·30 표시·중앙 분리봉 등.
- 최신 수치: BasePart 117,977 / descendants 141,982 / stage full / built 439.
  hard gate: walkCrossingRoad 0, poleInRoad 0, propsOnRoad 0, lineThroughJunction 0, seamGaps 0.
  `audit_sidewalkOnRoad` 222→209, `audit_walksTrimmed` 39→35.
- 진행 원장: `data/observations/jeongha_roadview_completion_ledger.json`.
  **아직 정하동 전체 완료 아님.** 코어 991개 중 현 모델 도로 25m 이내 620개, 25m 밖 371개 → RoadNetwork 누락·오프셋 조사 필요.

## 2026-12-26 Scene 1 통합 레인별 회귀·요청 사항 (통합자 + 비평가 패스 1–2)

### `facade` (6707af3, PASS — 아래 4건 후속 수정 요청)
1. **[CRITICAL 야간 회귀]** `facade` 의 새 어두운 창유리가 `NightLights` 창문 점등 훅과 맞지 않아 `v01`–`v06`, `v08` 야간 상층/학교/아파트 창문 점등이 거의 사라짐.
2. **Play 모드 콘솔 오류 (`MaterialLibrary.luau:262-275`)**: `MaterialVariant.BaseMaterial` 은 `PluginSecurity` 전용이라 Play 서버 기동 시 `Builder.build()` → `MaterialLibrary.ensure()` 에서 반복 오류 발생. `RunService:IsRunning()` 또는 `pcall` 가드 필요.
3. **학교 정문 아티팩트 (`director_look_2116`, `src/shared/Build/Kits/School.luau:521-575`)**: 남측 교문 기둥 상단 `SolarTruss_1/2` + 경사 `SolarPanel_1/2` 가 격자 기둥 위 기울어진 검은 판으로 보이고, `SolarDisplayBox`(`leftPostZ + 0.92`, `gateX + 0.18`)가 기둥 옆 허공에 떠 있음. 로드뷰 파노라마 대조 후 보정 또는 제거 필요.
4. **외관 정확도 (`critic_review.md` Pass 2A)**: `v01` 교문 기둥이 매끈한 회색(실제 적벽돌), `v07` 학교 남동 모서리 계단동/노란 원창 누락, 강남1길 81(`v02`) 짙은 슬레이트 타일 대신 옅은 회색.

### `signs` (435fece — FAIL by eye, `urgent_signs_text` 대기)
1. **초소형 글자 (~2–8 px, 6/8 뷰)**: `Mellow Black COFFEE`, `눈높이 예스클래스`, `Lucy's Englishbuddy`, `DAICLO`, `지앤미`, `정하 우리약국`, `강남미래의원`, `BEER OAK`, `권민성수학`, `bhc CHICKEN`, `7-ELEVEN` 등이 8px 이하 점/선 또는 빈 백색·황색 상자로 보임.
2. **야간 부유 백색 사각 테두리 (`v08_south_commercial_night.png`)**: 중앙 지평선 공중에 밝은 흰 테두리 박스 부유. `지앤미` 2층 간판과 2층 창문 겹침(`v05`).

### `life` (39e0da1)
1. **항공 시점 시안(청록) 연무 (`owner_parking_integ`)**: 공중 조망에서 `Atmosphere` 의 시안 연무가 시야를 덮어 단지·도로가 흐려짐. `Atmosphere.Color`/`Decay`/`Haze`/`Density` 를 중립·저밀도로 완화 필요.
2. **야간 도로 암흑**: `v01`–`v08` 야간 6/8 뷰에서 학교 앞 가로등 조명권이 어두움(Pass 2 반영 여부 비평가 검증 중).

### `nature` (e097fb7 + `owner_parking_integ`)
1. **중복 호출 제거 완료 (integ)**: `Streetscape/Trees.luau:2743` 의 중복 `ApartmentSite.buildAll(ctx)` 제거(`Builder.luau` 단일 호출 유지).
2. **방벽 무광 콘크리트 회색 임시 적용 (integ)**: `PerimeterBarrier.luau` 의 `Neon` + `BarrierHorizonSync` 제거 → 무광 콘크리트 회색(`RGB 142-152`, 야간 백색 발광 차단). 향후 `nature` 의 그래피티 월 커밋으로 교체 시 일반 셰이딩 재질 유지(야간 자체 발광 금지).
3. **잡초 회귀 (`urgent_nature_weeds`)**: `WallWeeds` 가 횡단보도 흰 줄(`v05`) 및 차도 아스팔트 중앙(`v08`)에 생성됨; `SchoolLandscaping` 관목이 화단 없이 맨 보도 위에 놓임(`v07`).

### `street` (확인 사항)
1. **학교 정문 앞 보도 녹색 반구+막대 (`director_look_2116`)**: `v01` 정문 앞 보도에 녹색 반구 + 기울어진 막대 노출(매립 쓰레기통/보도 소품 확인 — `street a13c1ae` `fix floating signals and buried bins` 반영 후 재확인 예정).
