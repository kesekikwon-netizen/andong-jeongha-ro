# Streetscape — 전 도로 가로경관 생성기

작성 2026-12-16. 위치: `src/shared/Build/Streetscape/` (Rojo에서 `init.luau` 폴더 = ModuleScript `Shared.Build.Streetscape`).

RoadNetwork(로드뷰 주행선, 115개 도로)를 등급별로 나눠 **보도·연석·경사로·측구·노면표시·가로수·배전주/전선·가로등·소품·표지·담장/마당·노면 노후화**를 결정론적으로 만듭니다.
학교 둘레 Streets/StreetsJeongha 구간은 이미 Street/StreetFurniture/StreetscapeDetail이 꾸미므로 **기본값으로 건너뛰고**, 충돌 회피용으로만 씁니다.

## 파일

| 파일 | 역할 |
| --- | --- |
| `init.luau` | 공개 API: `build`, `estimate`, `clear`, `summary` |
| `Util.luau` | 해시/난수, 벡터·프레임, 파트 팩토리(Geometry.box 경유 + Role), Beam 전선, LOD 표, 예산 |
| `Classes.luau` | 등급 규격(대로/2차로/골목) + 노면표시 치수 + 색 |
| `RoadIndex.luau` | 도로 색인(격자 해시), 교차로·T자 접속 판정, LOD 배정, 어린이보호구역 판정 |
| `Clearance.luau` | 건물과의 충돌(공간 질의·레이캐스트) + 자체 점유 격자 |
| `Sidewalks.luau` | 보도(인터로킹), 화강석 경계석(1m 단위·균열·침하), 연석 경사로 + 점자블록, 골목 L형 측구 |
| `Markings.luau` | 횡단보도·정지선·차로 점선·골목 황색/백색선·거주자 우선주차·어린이보호구역 적색포장 |
| `Utility.luau` | 콘크리트 배전주, 완철/애자, 주상변압기, 보안등, 전선(특고압·저압·통신 다발·여유장·접속함), 인입선, 대로 강관 가로등 |
| `Trees.luau` | 은행나무·벚나무·느티나무(가로수), 소나무·감나무(정원수), 보호틀·지주목 |
| `Props.luau` | 맨홀·빗물받이·볼라드·표지(정지/30/어린이보호구역/주정차금지/도로명판)·도로반사경·버스쉘터·신호등·골목 생활소품 |
| `Walls.luau` | 골목 담장(벽돌/블록/미장)·대문·마당 바닥·정원수 |
| `Wear.luau` | 아스팔트 보수 패치·굴착 복구 띠·균열·물웅덩이 영역 |
| `Ground.luau` / `Zones.luau` | 지반 구획(주차장·마당·잔디·흙·광장). Zones는 확인된 곳만 넣는 데이터(현재 비어 있음) |
| `LodCuller.luau` | 클라이언트 거리 LOD(근거리 디테일 태그를 멀리서 숨김) |

## 등급 규격 (차도 폭 추정치로 판정, verified=false)

| 등급 | 판정 | 보도 | 가로수 | 전주 경간/높이 | 가로등 | 노면표시 |
| --- | --- | --- | --- | --- | --- | --- |
| 대로 | 폭 ≥ 10m (충효로·정하로) | 3.0m | 8m (은행·느티) | 38m / 12m | 강관 25m 엇갈림 + 보안등 | 횡단보도·정지선·차로 점선·신호등·버스쉘터 |
| 2차로 | 7.5~10m (강남1길) | 2.0m | 10m (벚·은행·느티) | 35m / 12m | 전주 보안등 | 횡단보도·정지선 |
| 골목(6m) | 5.5~7.5m | 없음, 측구 0.45m | 없음(마당 정원수) | 30m / 10m | 전주 보안등 | 큰길 입구 정지선, 황색/백색선, 거주자 우선주차(45%) |
| 골목(5m) | < 5.5m | 없음, 측구 0.35m | 없음(마당 정원수) | 28m / 10m | 전주 보안등 | 없음 |

노면표시 치수: 차선 15cm, 횡단보도 폭 4m·줄무늬 50cm·간격 60cm(차량 진행방향과 나란함), 정지선 45cm(횡단보도 2m 앞, 진입 차로 절반), 점선 3m 도색/5m 간격, 평행주차 2.0×6.0m.
중앙선·길가장자리선(폭 7.5m 이상)은 기존 RoadNet 키트가 그으므로 여기서는 긋지 않습니다.

## API

```lua
local Streetscape = require(ReplicatedStorage.Shared.Build.Streetscape)

-- folder: 건물이 다 지어진 District 폴더(Workspace 안). 건물·담장과 겹치는 조각은 좁히거나 건너뜀.
local model, stats = Streetscape.build(folder, {
	seed = 20261216,       -- 결정론 시드
	lod = "auto",          -- "auto" | "near" | "mid" | "far"
	focus = Vector3.zero,  -- auto LOD 초점(m, 원점=정문)
	nearRadius = 300,      -- 이 거리 안 도로 = near
	midRadius = 520,       -- 그 밖~이 거리 = mid, 더 멀면 far
	maxParts = 60000,      -- 파트 예산(초과 시 뒤 단계부터 잘림)
	features = { wear = true, walls = true }, -- sidewalks/markings/utility/trees/props/walls/ground/wear
	lampsOnPoles = true,   -- 전주 보안등. RoadNet.placeLights 를 계속 쓰면 false
	schoolStreets = false, -- 학교 둘레 구간에도 생성할지
	zones = nil,           -- Zones 데이터 대체
	parent = nil,          -- 기본 folder
})
print(Streetscape.summary(stats))

local est = Streetscape.estimate({})  -- 월드 없이 상한 견적(만들고 바로 버림)
Streetscape.clear(folder)             -- 재빌드 전 이전 결과 제거
```

stats: `parts, beams, byRole{Role→개수}, byStage{단계→파트, 실패=-1}, byLod{near/mid/far}, roads, ms`.
결과 모델: `Streetscape` 아래 `Road_###_도로명`(Attribute `LOD`, `class`, `classLabel`, `width`, `verified=false`) + `Utility`(전주·전선). 루트 Attribute: `parts, beams, roads, buildMs, stage_*`.

## Builder 배선 (통합 담당용)

`Builder.build()`에서 **ExteriorPbr.apply / SignSurface.fixModelSigns 뒤**(아니면 재질 후처리가 나뭇잎·잔디까지 콘크리트로 바꿈), 건물·실내 정리 뒤에 호출합니다.

```lua
local Streetscape = require(script.Parent.Streetscape)
...
-- 기존: local poles = RoadNet.placeLights(folder)  ← lampsOnPoles=true 면 끄기(보안등 중복)
...
local okPbr, pbrStyled = pcall(ExteriorPbr.apply, folder)
local okSigns, signsFixed = pcall(SignSurface.fixModelSigns, folder)
-- ↓ 여기
local okSs, ssModel, ssStats = pcall(Streetscape.build, folder, { seed = 20261216 })
if okSs then
	folder:SetAttribute("streetscapeParts", ssStats.parts)
	print(Streetscape.summary(ssStats))
else
	warn("[Builder] Streetscape.build failed:", ssModel)
end
```

- `RoadNet.placeLights`를 유지하려면 `lampsOnPoles = false`. 유지해도 기존 등 자리는 점유로 잡아 겹치지 않게 피합니다.
- 재질 패스가 이 모델을 다시 돌 경우 `Role` Attribute가 있는 파트는 건너뛰거나 Role 표로 처리해 주세요.
- 클라이언트 LOD: `require(ReplicatedStorage.Shared.Build.Streetscape.LodCuller).start({ nearM = 120, midM = 260 })` (태그 `StreetscapeNear`/`StreetscapeMid` 파트를 거리 밖에서 LocalTransparencyModifier=1).
- 계절 패스: `CanopyGinkgo`(가을 노랑), `CanopyCherry`(봄 분홍), `TreeFruit`(감, 가을만) Role로 색을 바꾸면 됩니다.
- 우천: `PuddleZone`(Attribute Wet) Reflectance/색을 바꾸면 물웅덩이가 됩니다.

## Role 목록 (재질 패스용)

- 노면: `Crosswalk, StopLine, LaneDash, EdgeLineYellow, EdgeLineWhite, ParkingLine, RoadText, SchoolZonePaving, AsphaltPatch, AsphaltTrench, AsphaltCrack, PuddleZone, OilStain, ManholeCover, ManholeRing, ManholeCoverSquare, DrainGrate` (페인트 파트는 Attribute `Wear` 0~1)
- 보도: `SidewalkPaving, SidewalkBand, SidewalkEdgeBand, Curb, CurbCracked, CurbChipped, CurbLowered, CurbRampPaving, CurbRampSlope, TactilePaving, AlleyGutter, GutterChannel, TreeGrate, TreePitSoil`
- 전기·통신: `UtilityPole, PoleSafetyYellow, PoleSafetyBlack, PoleSafetyWrap, Crossarm, Insulator, PoleTransformer, TransformerBushing, TransformerBracket, PoleLampArm, PoleLampHead, PoleLampLens, CableClamp, PoleNumberPlate, PoleStepBolt, PoleFlyer, PoleTerminalBox, CableClosure, WireHook, LampBase, LampPole, LampArm, LampHead, LampLens` / Beam: `PowerLine, LowVoltageLine, TelecomCable, ServiceDrop, CableCoil`
- 나무: `TreeTrunk, TreeBranch, TreeStake, TreeFruit, CanopyGinkgo, CanopyCherry, CanopyZelkova, CanopyPine, CanopyPersimmon`
- 소품·표지: `Bollard, BollardReflector, BollardStone, SignPost, SignPlate, SignFace, SignSchoolZone, SignStreetName, MirrorPost, MirrorRim, MirrorGlass, SignalPole, SignalArm, SignalHead, SignalLamp, PedSignalHead, PedSignalLamp, ShelterPost, ShelterRoof, ShelterGlass, ShelterBench, ShelterSign, BusInfoDisplay, RubberBasin, FoamBox, ClayPot, PotPlant, PlasticChair, WaterMeterLid, TrashBag`
- 담장·지반: `WallBrick, WallBlock, WallPlaster, WallCoping, WallStain, Gate, GatePier, YardConcrete, YardGrass, YardDirt, ParkingLotAsphalt, PlazaPaving, WheelStop`

## 파트 견적 (2026-12-16, 오프라인 실행 기준)

Roblox 모의 환경(luau CLI)에서 실제 코드를 돌려 센 값입니다. 월드 충돌 검사가 없는 상태라 보도·전주·나무는 **상한**이고, 담장은 "길가 40%가 마당 있는 집"으로 가정했습니다. 실제 빌드에서는 건물 저촉 조각이 빠져서 더 적게 나옵니다.

| 설정 | 파트 | Beam(전선) |
| --- | --- | --- |
| 기본(auto: 300m near / 520m mid) | 약 16,600 | 약 1,650 |
| 전부 near | 약 21,900 | 약 1,880 |
| 전부 mid | 약 9,300 | 약 1,530 |
| 전부 far | 약 3,600 | 약 820 |

단계별(기본): 보도 3.9k, 노면 0.9k, 전주·전선 4.0k, 가로수 0.9k, 소품 2.1k, 담장·마당 4.2k, 노후화 0.5k. 목표 상한 60k 대비 여유가 커서 maxParts 로 잘릴 일은 없습니다. 전선은 Beam이라 파트 수에 들어가지 않습니다(Attachment 2개/가닥).

## 한계 / 다음 단계

- 도로 폭·위치 외 시설물 위치는 전부 추정(verified=false). 로드뷰 장면별로 전주·가로수·표지 위치를 고정하려면 도로별 오버라이드 데이터가 필요합니다.
- Zones(주차장·공터)는 비어 있습니다. 위성으로 확인한 곳부터 채우세요.
- 교차로 모서리 보도(곡선 귀퉁이)는 아직 각진 틈으로 남습니다.
- 표지 앞뒤 방향·웨지 역삼각형 방향은 Studio 화면으로 한 번 확인이 필요합니다.


## v2 (2026-12-17) — 한글 글꼴 · 노면 도로명 · Session 3 가로 요소 · 미세 소품 · 학교 둘레 오버레이 · Stage-0 점검

### 새 파일
- `KoreanStreet.luau` — Session 3 회랑 요소, 노면 도로명, 미세 소품, 학교 둘레 오버레이, Stage-0 자체 점검(audit)
- `Vehicles.luau` — 다부재 주차 차량(경차/세단/SUV, 근거리 약 34파트, 중거리 8파트)과 이륜차(11파트). 상자 2개짜리 차 없음

### 바뀐 파일
- `Util.luau` — 글꼴을 한곳에서 관리(`Util.KOREAN_FONT_FAMILY / _WEIGHT / _FALLBACK`, `Util.applyKoreanFont`), `Util.label`이 이 함수를 씀(GothamBold 제거). `Util.skip`(생략 사유 집계), `Util.CORNER_R = 1.5`
- `RoadIndex.luau` — Road에 `overlay, roadTop, walkTop, curbTop, crossS` 추가(학교 둘레: 0.20 / 0.45 / 0.32 = Street 키트 높이). `RoadIndex.inCarriageway`, `RoadIndex.crossingHit`(나란한 이음매 토막은 무시)
- `Sidewalks.luau` — **연석·보도·측구를 교차로 모서리에서 자름**: 덩어리마다 0.5m 간격으로 검사해, 연석선이 교차 도로 차도 반폭 + CORNER_R 안에 있거나 바깥선이 교차 도로 차도 안에 있으면 그 구간을 뺌. 예전에는 원경에서 12~24m 덩어리의 가운데 한 점만 검사해서 연석이 교차로를 가로지를 수 있었음
- `Markings.luau` — 주차 구획 위치를 `ctx.shared.parking[id].bays`에 기록(차량 배치용). 정지선 폭 = 진입 차로(중앙 0.15m ~ 가장자리 0.15m 안쪽)이고 이 동작은 바꾸지 않음
- `Props.luau` — `Props.manholes/drains`를 공개하고 (dy, fromS) 인자 추가. 보도 판정을 `r.walk > 0`으로 바꿈(학교 둘레 빗물받이는 연석 앞에 둠)
- `Wear.luau` — 도로 1개 단위 `Wear.road(ctx, r, parent, dy)`
- `init.luau` — 새 단계 `korean`(props 뒤), `overlay`(wear 뒤), audit, stats 필드 `overlayRoads / skipped / audit / auditOk`, 요약에 audit·skipped 표시. VERSION `2026-12-17-v2`

### 새 옵션
| 옵션 | 기본 | 뜻 |
| --- | --- | --- |
| `schoolStreets` | false | `true` = 학교 둘레도 전부 생성(중복), `"overlay"` = 기존 Street/StreetFurniture/StreetscapeDetail와 겹치지 않는 층만 |
| `schoolOverlayOnly` | false | `schoolStreets = "overlay"`와 같음 |
| `overlayLayers` | {} | 층 끄기: `wear, manholes, drains, tactile, redCurb, flex, studs, trash` = false |
| `session3` | 기본 회랑 | false = 끔. 표를 주면 `KoreanStreet.SESSION3_DEFAULT` 일부를 덮어씀(`xMin,xMax,zMin,zMax,redPavingXMax,park{xMin,xMax}`) |
| `roadNames` | `KoreanStreet.ROAD_NAMES` | 노면 도로명 회랑. false = 끔. 기본: 남측 동서 도로(z 86~118) **강남1길**, 북측 동서 도로(z -125~-55) **강남5길** (로드뷰 Session 4 Shot 22–23, VWorld 주소와 일치) |
| `microClutter` | true | 도로표지병, 교차로 모서리 탄력봉, 종량제·재활용 더미, 골목 이륜차 |
| `parkedCars` / `parkedCarFill` | true / 0.45 | 합법 평행주차 구획(거주자 우선주차)에 차량 배치. 교차로에서 상대 반폭 + 5m, 횡단보도에서 ±6m 안의 구획은 비움 |
| `audit` / `auditFix` | true / true | Stage-0 점검: 기둥·표지·볼라드·탄력봉·난간 기둥·가로수가 차도, 교차로 상자, 횡단보도(차도 부분) 안에 있으면 집계. auditFix면 그 파트와 같은 자리 부속(완금·애자·등기구·표지판)을 지움 |

학교 둘레 오버레이가 만드는 것: 노면 노후화(패치·균열·물웅덩이, 노면 0.20m 기준), StreetscapeDetail 범위 밖 맨홀(level 2 도로는 앞 198m 뒤만)과 빗물받이(앞 120m 뒤만), 모서리 점자블록, 모서리 10m 적색 연석, 탄력봉, 중앙 황색 복선 사이 표지병, 종량제 더미. **전주·가로등·전선·표지판은 만들지 않음**(StreetscapeDetail과 Blocks가 이미 만듦).

Session 3 회랑(남측 동서 도로, 강남1길 남단)에 넣는 것: 생성 도로 중 폭 7.5m 미만에만 황색 중앙선 복선(교차로와 횡단보도 4m+1.5m 앞에서 끊음), 적색 연석 도색(윗면 + 차도쪽 면, 교차로 상대 반폭 + 1m과 CORNER_R에서 끊고 2m 단위 마모 칸), 보도 포장(x < 137 적색 블록 + 회색 연석쪽 띠, 그 동쪽은 회색 석재. 생성 도로는 기존 포장 색만 바꾸고 학교 도로는 보도 위 0.008m 층), 서단 남측 공원(x -90~-40, 추정) 흰색 판다 컷아웃 난간(2m 경간, 머리·귀·눈 컷아웃).

높이 층(m, 같은 높이에 겹치는 면 없음): 노면 → 노후화 +0.002~0.010 → 도로명 문구 +0.012 → 도색 +0.016 → 표지병 +0.03. 학교 도로 보도는 윗면 0.45 기준으로 포장 +0.002~0.010, 점자 +0.002~0.020. 적색 연석 도색은 연석 윗면 +0.002~0.010이고 차도쪽 면에서 0.006 띄움.
충돌: 얇은 판·도색·유리·부속 = CanCollide false. 차체, 바퀴, 기둥, 탄력봉, 난간 기둥·윗난간 = true. 모든 파트는 Anchored이고 표면은 Smooth(Geometry.box).

### Builder 배선 (통합 담당용, v2)
```lua
local okSs, ssModel, ssStats = pcall(Streetscape.build, folder, {
	seed = 20261216,
	lampsOnPoles = true,
	schoolStreets = "overlay", -- 01_gate / 02_shops 학교 둘레에 비중복 층
})
if okSs then
	folder:SetAttribute("streetscapeParts", ssStats.parts)
	print(Streetscape.summary(ssStats)) -- audit checked/inRoad/inCrossing/removed + skipped 사유
	if not ssStats.auditOk then warn("[Builder] Streetscape audit: standing parts in road") end
end
-- 글꼴 교체(1줄): Streetscape.Util 을 require 해서
-- Util.KOREAN_FONT_FAMILY = "rbxasset://fonts/families/SourceSansPro.json"
```
- ExteriorPbr.applyRoles에 추가할 Role: `CurbPaintRed, CenterLineYellow, RoadStud, RailPost, RailBar, RailPandaHead, RailPandaEar, RailPandaCutout, FlexBollard, FlexBollardBase, FlexBollardBand, RecycleNetBag, RecyclePetBag, CardboardStack, Car*(CarBody, CarGlass, CarRoof, CarWindshield, CarRearGlass, CarHood, CarTrunk, CarPillar, CarBumper, CarGrille, CarHeadlight, CarTaillight, CarMirror, CarTire, CarHub, CarWheelWell, CarPlate), Scooter*`. 포장 오버레이는 기존 `SidewalkPaving / SidewalkEdgeBand`를 쓰고 `PavingTone` = red/grey 속성을 붙임. Role 파트는 색을 유지해 주세요.
- 노면 문구 방향은 기존 "어린이보호구역" 문구와 같은 규칙(`Util.frame(p, -travel)`, Top 면)을 따름. Studio 캡처로 한 번 확인이 필요함.
- `Util.KOREAN_FONT_FAMILY` 기본값은 Ui/Theme.FONT와 같은 NotoSansKR.json. 문구가 안 보이면 SourceSansPro.json으로 바꾸면 됨(한글은 어느 쪽이든 시스템 폴백으로 그려짐).

### 파트 견적 (v2, 오프라인 luau 모의 실행, 월드 충돌 검사 없음 = 상한)
| 설정 | v1 | v2 | 증감 |
| --- | --- | --- | --- |
| 기본(auto, 학교 둘레 끔) | 16,600 | 20,014 | **+3,400** (korean 단계 3.5k: 차량 90대 ≈ 2.3k, 표지병, 탄력봉 73, 더미 27, 이륜차 26, 판다 난간, 적색 연석, 중앙선) |
| `schoolStreets = "overlay"` | 16,600 | 21,270 | **+4,700** (overlay 단계 0.8k, 오버레이 도로 14개) |
| 전부 near | 21,900 | 26,340 | +4,450 |
| 전부 mid | 9,250 | 10,360 | +1,100 |
| 전부 far | 3,625 | 3,725 | +100 |
Beam 수는 변하지 않음(1,648). 결정론 유지(같은 seed면 같은 결과). 모의 월드(test_world)에서도 오류 없이 audit가 동작함. 남은 점검 결과 차도 안 기둥류 5개(기존 Props 표지·볼라드)는 auditFix가 지움.

### 한계
- 판다 난간 x 범위(-90~-40)와 적색/회색 포장 경계(x 137)는 로드뷰 경도에서 환산한 추정값이라 verified=false.
- 학교 둘레 Street 키트 보도와 연석은 이 모듈 밖에서 전체 길이로 깔려 교차로를 가로지름. Street.luau를 이 모듈의 `cornerPieces`와 같은 방식으로 잘라야 함(통합 담당).

