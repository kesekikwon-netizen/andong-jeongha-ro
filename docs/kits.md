# 외관 디테일 키트 (Kits) — API 문서

작성 2026-12-16. 결정: 영인님 지시로 **실사에 가깝게(GTA6급 디테일 목표)**. 박스 전용 모델링 제한을 풀고
창틀·살·창턱·들어간 유리·난간·쐐기 지붕을 쓴다. **로드뷰 이미지는 절대 텍스처로 굽지 않는다**(상시 지침 7).

파일 (모두 \`src/shared/Build/Kits/\`, 새 파일만 추가 — 기존 모듈·Builder 는 건드리지 않음)

| 파일 | 내용 |
| --- | --- |
| \`KitCommon.luau\` | 공용: 미터↔스터드, 벽/수평 프레임, LOD·예산, 시드 RNG, 풍화 색, Role 태깅, 템플릿 복제 |
| \`WindowKit.luau\` | 창 (4면 틀·세로살·가로살·창턱·리빌·들어간 유리·셔터박스·실외기 받침·방범창·빗물 얼룩) |
| \`BalconyKit.luau\` | 아파트 발코니(확장형 새시 / 개방형 난간) · 상가주택 소형 발코니 · 아파트 입면 스택 |
| \`RoofKit.luau\` | 평지붕(파라펫·두겁석·우레탄 방수) · 박공/모임/외쪽 쐐기 지붕 · 골강판 · 옥탑방 |
| \`RooftopEquipment.luau\` | 물탱크 · 실외기 · 안테나/접시 · 계단실 · 난간 · 태양광 · 자동 배치 |
| \`FacadeTrim.luau\` | 층간 석재 띠 · 모서리 기둥 장식 · 코니스 · 1층 상가 전면 · 맞벽 마감 · 우수관 |

## 공통 규약

- **단위**: 전부 미터. 좌표계 원점 = 학교 정문, +X 동, +Z 남 (상시 지침 6). 스터드 변환은 \`Geometry\`/\`Config.StudsPerMeter\` 만.
- **파트 생성**: 모두 \`Geometry.box\` 경유 (쐐기·코너쐐기·원통은 \`shape = Enum.PartType.Wedge / CornerWedge / Cylinder\`).
  템플릿 복제(\`Clone\`)만 예외. Geometry 에 쐐기 전용 헬퍼가 없어서 shape 옵션을 썼다.
- **공통 시그니처**: \`Kit.fn(parent, cf, spec, style?, seed?, lod?, budget?) -> KitResult\`
  - \`cf\`: 미터 단위 월드 CFrame (아래 프레임 규약)
  - \`spec\`: 치수·형식 테이블 (각 함수 표 참고)
  - \`style\`: 색 덮어쓰기(\`wallColor\`, \`frameColor\`, \`glassColor\`, \`roofColor\` …) + \`weathering\`(0~1, 없으면 시드로 3종 중 선택)
  - \`seed\`: \`number | string | Random | nil\` — 같은 시드면 항상 같은 결과
  - \`lod\`: \`"near" | "mid" | "far"\` (숫자 1/2/3 도 가능). 생략하면 \`budget.lod\`, 그것도 없으면 near
  - \`budget\`: \`KitCommon.newBudget(lod)\` — **건물 1동에 하나 만들어 그 건물의 모든 키트 호출에 같이 넘긴다**
- **KitResult**: \`{ model: Model?, instances: {BasePart}, parts: number, lod: Lod?, dropped: number }\`
  (\`dropped\` = 예산 초과로 생략된 파트 수. \`FacadeTrim.storefront\` 는 \`signArea\` 추가)
- **예산 티어**: near 120 / mid 40 / far 10 (건물당, \`KitCommon.BUDGETS\`). 키트는 중요한 파트부터 쌓고, 예산이 모자라면
  창·창격자는 near→mid→far 로 자동 강등, 나머지는 덜 중요한 디테일부터 생략한다.
- **프레임 규약**
  - 벽 부착(창·발코니·상가 전면·입면 띠): \`cf = KitCommon.wallFrame(위치, facing, yawOffset?)\`.
    \`cf.LookVector\` = 벽 바깥 법선(로컬 -Z), 로컬 +X = 벽을 따라가는 방향. facing = \`"south" | "north" | "east" | "west" | 각도(0=남, 90=동)\`.
    지구 회전각(+6.5°)은 \`yawOffset\` 으로 더한다.
  - 수평(지붕·옥상): \`cf = KitCommon.flatFrame(위치, yawDeg?)\` — 로컬 X = width, Z = depth. 옥상 설비의 "정면"은 LookVector(로컬 -Z).
- **Role 어트리뷰트**: 키트가 만든 모든 BasePart 에 \`part:GetAttribute("Role")\` 이 있다 → 재질 패스가 Role 별로 MaterialVariant 배정.
  풍화가 의미 있는 파트엔 \`Weathering\`(0~1) 도 붙는다. Model 에는 \`Kit\`, \`Lod\`, \`Weathering\` 어트리뷰트.

### Role 목록 (재질 패스 매핑용)

창: \`WindowGlass WindowFrame WindowSill WindowReveal WindowGrille ShutterBox ACBracket ACUnitBody ACFanGrille WeatherStain\`
발코니: \`BalconySlab BalconySpandrel BalconyPartition ACLouver RailingTopRail RailingRail RailingPost RailingBaluster RailingInfillBars RailingGlass Coping\`
지붕: \`Parapet Coping RoofDeckUrethane RoofDeckSheet RoofDrain RoofStain GableWall RoofMetalSheet RoofMetalRib RoofTile RoofShingle RoofRidge RoofFascia RoofGutter RooftopRoomWall Door Canopy\`
옥상: \`WaterTankPanel WaterTankPanelSeam WaterTankPE WaterTankSteel WaterTankHatch ConcretePad SteelFrame Pipe PipeCover AntennaMast AntennaElement SatelliteDish PenthouseWall VentLouver Step SolarPanel\`
입면: \`FloorBandStone Pilaster BaseCourseStone Cornice StorefrontGlass StorefrontFrame StorefrontKickplate SignBand RollShutterBox RollShutter RollShutterGuide DoorHandle AwningFabric Canopy PartyWall DrainPipe\`

> 통합 시 주의: 현재 \`ExteriorPbr.apply\` 는 파트 **이름**과 스타일로 재질·색을 덮어쓰고 색을 55% 평균 쪽으로 당긴다.
> 키트 파트는 \`Role\` 어트리뷰트가 있으면 Role 기준으로 처리하거나, 적어도 \`WeatherStain/RoofStain\`(반투명)·\`WindowGlass\`(반사율)·
> \`RollShutter\`·\`AwningFabric\` 은 건너뛰기를 권장한다.

## 측정한 파트 수 (Lune 런타임으로 실제 실행해 집계)

| 호출 | near | mid | far |
| --- | ---: | ---: | ---: |
| WindowKit.build apartment 1.5×1.4 | 11 | 4 | 1 |
| … apartment_living 3.0×2.2 (4분할+가로살) | 14 | 4 | 1 |
| … villa / shophouse | 11 | 4 | 1 |
| … school 2.4×2.0 (3분할+가로살) | 13 | 4 | 1 |
| … bathroom 0.6×0.6 | 10 | 3 | 1 |
| … villa + 방범창 + 실외기 + 셔터박스 | 23 | 4 | 1 |
| WindowKit.grid 4층×3열 (2~4층 9창) | 113 | 36 | 9 |
| BalconyKit.unit 확장형 + 실외기 루버 | 11 | 6 | 1 |
| BalconyKit.unit 개방형 유리난간 | 7 | 5 | 1 |
| BalconyKit.unit 상가 철제(살대 포함) | 20 | 4 | 1 |
| BalconyKit.stack 15층 × 4세대 확장형 | 79 | 35 | 4 |
| RoofKit.flat 12×9 | 12 | 5 | 4 |
| RoofKit.pitched gable 금속 10×7 (골 포함) | 29 | 5 | 4 |
| RoofKit.pitched hip 기와 12×8 | 15 | 10 | 6 |
| RoofKit.pitched hip 정사각 8×8 | 12 | 8 | 4 |
| RoofKit.pitched shed 6×4 | 2 | 2 | 2 |
| RoofKit.rooftopRoom | 8 | 3 | 1 |
| RooftopEquipment.waterTank panel / round | 6 / 4 | 3 / 2 | 1 / 1 |
| RooftopEquipment.acUnit small / large | 5 / 6 | 2 / 3 | 1 / 1 |
| RooftopEquipment.antenna yagi / dish | 8 / 4 | 2 / 2 | 1 / 1 |
| RooftopEquipment.stairPenthouse | 10 | 3 | 1 |
| RooftopEquipment.railing 8m | 9 | 4 | 1 |
| RooftopEquipment.solarPanel | 3 | 1 | 1 |
| RooftopEquipment.scatter 12×9 | 37 | 15 | 6 |
| FacadeTrim.floorBands 4층 | 6 | 3 | 0 |
| FacadeTrim.pilasters | 4 | 2 | 0 |
| FacadeTrim.cornice | 3 | 1 | 0 |
| FacadeTrim.storefront 7m 어닝 / 5m 평캐노피 셔터닫힘 | 17 / 14 | 4 / 4 | 2 / 1 |
| FacadeTrim.partyWall 4층 | 8 | 2 | 0 |

건물 1동 시나리오(상가주택 4층 10×9m, 예산 공유, 호출 순서 상가→지붕→띠→창→옥상):
near 106/120 (상가 19, 지붕 11, 띠 6, 창 36 = 9창 모두 mid로 통일, 옥상 34) · mid 35/40 · far 10/10.
→ **near 120 이면 9창이 near(≈100파트)로 못 들어간다.** 도로에 면한 근경 건물은 near 예산을 200~250 으로 올리거나
\`WindowKit.grid\` 의 \`skip\` 으로 1~2층만 near 로 찍는 방식을 권장.

## 예시 호출

\`\`\`lua
local Kits = ReplicatedStorage.Shared.Build.Kits
local KitCommon = require(Kits.KitCommon)
local WindowKit = require(Kits.WindowKit)
local BalconyKit = require(Kits.BalconyKit)
local RoofKit = require(Kits.RoofKit)
local RooftopEquipment = require(Kits.RooftopEquipment)
local FacadeTrim = require(Kits.FacadeTrim)

-- 건물 1동: 중심 (ox, oz), 폭 10 × 깊이 9, 4층(층고 3.2), 정면 남향, 지구 회전 +6.5°
local budget = KitCommon.newBudget("near")            -- 근경. mid/far 도 같은 방식
local face = KitCommon.wallFrame(Vector3.new(ox, 0, oz + 4.5), "south", 6.5)
local roof = KitCommon.flatFrame(Vector3.new(ox, 12.8, oz), 6.5)
local style = { wallColor = Color3.fromRGB(214, 200, 180), weathering = 0.4 }
local seed = record.id                                  -- 건물 고유값(결정적)

-- 1) 1층 상가 전면 (간판 바탕판만 — 글자는 로드뷰 확인된 상호만 SignDetail 로)
local sf = FacadeTrim.storefront(model, face, { width = 10, bays = 4, canopy = "awning", shutter = "open" }, style, seed, nil, budget)
-- sf.signArea = { cf, width, height } → SignSurface/SignDetail 에 전달

-- 2) 창 1개
WindowKit.build(model, face * CFrame.new(-2.5, 5.5, 0), { width = 1.6, height = 1.4, type = "shophouse" }, style, seed + 1, "near", budget)

-- 3) 2~4층 창 격자 (입면 전체가 같은 LOD 로 통일됨)
WindowKit.grid(model, face, {
	width = 10, floors = 4, floorHeight = 3.2, columns = 3, startFloor = 2, sillHeight = 0.9,
	window = { width = 1.6, height = 1.4, type = "shophouse" },
	skip = function(floor, col) return floor == 3 and col == 2 end, -- 발코니 자리 등
}, style, seed + 2, nil, budget)

-- 4) 발코니: 상가주택 3층 가운데 소형 발코니 / 아파트 입면 전체
BalconyKit.unit(model, face * CFrame.new(0, 6.4, 0), { width = 2.4, kind = "shophouse" }, style, seed + 3, nil, budget)
BalconyKit.stack(model, aptFace, { units = 4, unitWidth = 6, floors = 15, floorHeight = 2.8,
	kind = "expanded", acLouver = "alternate", sashCols = 4 }, style, seed + 4, "mid", aptBudget)

-- 5) 층간 띠 · 모서리 · 코니스
FacadeTrim.floorBands(model, face, { width = 10, floors = 4, floorHeight = 3.2 }, style, seed + 5, nil, budget)
FacadeTrim.pilasters(model, face, { width = 10, height = 12.8 }, style, seed + 6, nil, budget)
FacadeTrim.cornice(model, face, { width = 10, height = 12.8 }, style, seed + 7, nil, budget)

-- 6) 맞벽(동쪽 측벽이 옆 건물과 붙음): 시멘트 무처리 + 간판/유리 금지 표식
FacadeTrim.partyWall(model, KitCommon.wallFrame(Vector3.new(ox + 5, 0, oz), "east", 6.5),
	{ width = 9, height = 12.8, floors = 4, floorHeight = 3.2 }, style, seed + 8, nil, budget)

-- 7) 지붕: 평지붕 + 옥상 설비 자동 배치
RoofKit.flat(model, roof, { width = 10, depth = 9, parapetHeight = 0.9, deck = "green" }, style, seed + 9, nil, budget)
RooftopEquipment.scatter(model, roof, { width = 10, depth = 9, antenna = true }, style, seed + 10, nil, budget)

-- 경사지붕 / 옥탑방 / 개별 설비
RoofKit.pitched(model, roof, { width = 10, depth = 7, kind = "gable", material = "metal", pitchDeg = 18, overhang = 0.45 }, style, seed, "near")
RoofKit.pitched(model, roof, { width = 12, depth = 8, kind = "hip", material = "tile" }, style, seed, "mid")
RoofKit.rooftopRoom(model, KitCommon.wallFrame(Vector3.new(ox - 2, 12.8, oz - 1), "south", 6.5), { width = 4, depth = 3 }, style, seed, "near")
RooftopEquipment.waterTank(model, roof * CFrame.new(3, 0, 2), { kind = "panel" }, style, seed, "near")
RooftopEquipment.acUnit(model, KitCommon.wallFrame(Vector3.new(ox, 12.8, oz + 3), "south"), { size = "small" }, style, seed, "near")
RooftopEquipment.antenna(model, roof * CFrame.new(-3, 0, -3), { kind = "yagi", height = 3 }, style, seed, "near")
RooftopEquipment.stairPenthouse(model, KitCommon.wallFrame(Vector3.new(ox - 3, 12.8, oz + 2), "south"), {}, style, seed, "near")
RooftopEquipment.railing(model, roof * CFrame.new(0, 0, -4.2), { length = 9, kind = "safety" }, style, seed, "near")
\`\`\`

## 함수별 spec

### WindowKit
- \`build(parent, cf, spec, style?, seed?, lod?, budget?)\` — cf = 개구부 중심, 외벽면 위.
  spec: \`width, height, type?("apartment"|"apartment_living"|"villa"|"shophouse"|"school"|"bathroom"), mount?("surface"|"cut"),
  cols?, rows?, transomRatio?, frameWidth?, frameDepth?, recess?, revealWidth?, sill?, sillDepth?, shutterBox?, acBracket?, grille?, stain?\`
  - \`surface\`(기본): 몸통이 꽉 찬 박스. 벽색 리빌을 recess 만큼 돌출시켜 유리가 들어가 보이게 한다.
  - \`cut\`: 벽에 실제 구멍을 낸 경우. 유리·틀을 벽 안쪽 recess 에 넣는다.
  - 프리셋 실측값: PVC 틀 폭 65~70mm, 알루미늄 50mm, 리빌 100~180mm, 창턱 45mm 두께. 유리 반사율 0.2~0.28.
  - 템플릿 키 = 형식·치수·색·풍화·변형(커튼/블라인드 4종)·옵션·LOD → 같은 창은 \`Clone\` 으로 찍는다.
- \`grid(parent, cf, spec, …)\` — cf = 입면 하단 중앙. spec: \`width, floors, floorHeight, columns, window, startFloor?=2, sillHeight?=0.9, skip?\`.
  입면 전체에 같은 LOD 를 고른다(섞임 방지).
- \`band(parent, cf, spec, style?, budget?)\` — 원경 층별 유리 띠 1파트/층.
- \`estimate(spec, style?, seed?, lod?) -> number\` — 비용 미리보기.
- \`PRESETS\` — 형식별 기본값 테이블(직접 수정 가능).

### BalconyKit
- \`unit(…)\` — cf = 외벽면, 발코니 바닥 높이, 폭 중앙. spec: \`width, depth?, floorHeight?, kind?("expanded"|"open"|"shophouse"),
  railing?("glass"|"metal"|"concrete"), partitionLeft?, partitionRight?, slabThickness?, sashCols?, acLouver?("left"|"right"), parapetHeight?, balusters?\`
- \`stack(…)\` — cf = 입면 하단 중앙. spec: \`units, unitWidth, floors, floorHeight?, startFloor?, depth?, kind?, railing?, sashCols?,
  acLouver?("left"|"right"|"alternate"), parapetHeight?, slabThickness?\`. 가로 요소는 층마다 한 줄, 세로 요소(유리·세로살·날개벽·루버)는 전 층 한 장으로 이어 파트를 아낀다.

### RoofKit
- \`flat(…)\` — cf = 몸통 윗면 중앙. spec: \`width, depth, parapetHeight?=0.9, parapetThickness?=0.2, coping?, deck?("green"|"gray"|"none"), drains?\`
- \`pitched(…)\` — spec: \`width, depth, kind?("gable"|"hip"|"shed"), pitchDeg?, overhang?=0.45, gableOverhang?=0.3,
  material?("metal"|"tile"|"shingle"), ridgeAxis?("x"|"z"), ribs?, gutters?, highSide?("back"|"front")\`.
  박공 = 박공벽 쐐기 2 + 경사판 2(처마 돌출 포함) + 용마루 + 처마판/홈통 + 박공 마감판 + 골강판 골.
  모임 = 가운데 쐐기 2 + 코너쐐기 4(처마까지 확장한 솔리드) + 처마판 4 + 용마루/추녀마루 캡.
  (Lune 실행 검증: 코너쐐기 꼭짓점이 용마루 양 끝 (±R/2, H) 에 정확히 모임. 방향이 틀리면 \`CORNER_APEX\` 상수만 고치면 됨)
- \`rooftopRoom(…)\` — cf = 옥탑방 바닥 중앙(LookVector = 출입문 쪽). spec: \`width?=4, depth?=3, height?=2.4, roof?("shed"|"flat"), window?\`

### RooftopEquipment
- \`waterTank\` spec: \`kind?("panel"|"round"|"stainless"), width?, depth?, height?, diameter?\`
- \`acUnit\` spec: \`size?("small"|"large"), stand?\` (LookVector = 팬 방향)
- \`antenna\` spec: \`kind?("yagi"|"dish"|"mast"), height?\`
- \`stairPenthouse\` spec: \`width?=2.8, depth?=4.2, height?=2.7, window?\`
- \`railing\` spec: \`length, height?=1.1, postSpacing?=1.5, kind?("pipe"|"safety")\` (cf 로컬 X = 길이 방향)
- \`solarPanel\` spec: \`width?=2, depth?=1, tilt?=25\`
- \`scatter(parent, roofCf, spec, …)\` spec: \`width, depth, parapetThickness?, penthouse?, tank?, acCount?, antenna?, solar?, railing?\`

### FacadeTrim
- \`floorBands\` spec: \`width, floors, floorHeight, startFloor?=2, bandHeight?=0.22, projection?=0.05\`
- \`pilasters\` spec: \`width, height, pilasterWidth?=0.4, projection?=0.06, plinth?\`
- \`cornice\` spec: \`width, height, depth?=0.3, layers?=3\`
- \`storefront\` spec: \`width, height?=3.6, bays?, doorBay?, kickHeight?=0.35, signBandHeight?=0.9, recess?=0.15,
  shutter?("open"|"closed"|"half"), canopy?("awning"|"flat"), awningColor?, signBand?\` → 반환에 \`signArea\`
- \`partyWall\` spec: \`width, height, floors?, floorHeight?, drainPipe?\` — 모델에 \`NoSigns=true\`, \`NoGlass=true\`
- \`drainPipe(parent, cf, { height, diameter? }, …)\`

## 검증 방법

- \`stylua --check src/shared/Build/Kits\`, \`selene src/shared/Build/Kits\`, \`rojo build -o %TEMP%\\kits_check.rbxl\`
- 타입: \`luau-lsp analyze --definitions=globalTypes.d.luau --sourcemap=sourcemap.json src/shared/Build/Kits\` (0 오류)
- 실행: Lune(\`@lune/roblox\`)으로 각 키트를 near/mid/far 로 실제 실행 → 파트 수·Role 태깅 100%·바운딩 박스·쐐기 방향 검사.
  Studio 화면 확인(상시 지침 2)은 통합 담당이 Builder 배선 후 진행.
