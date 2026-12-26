# SchoolWest 로드뷰 대조 패스 — 2026-12-25 (Studio 반영 완료)

대상: 열려 있던 `제목 없는 체험 - Roblox Studio`의 `Workspace.District.SchoolWest` 및 `안동강남초등학교` 서측 펜스.
근거: Kakao roadview 2026-03-17 촬영분, pano `1207454948`(+연속 노드 `1207454945, 4951, 4954, 4957, 4960, 4963, 4939, 4932, 4929, 4923`).
적용: Studio MCP `execute_luau` + 소스 동기화 → `Builder.build` 재실행 (Edit mode, 같은 열려 있는 Studio 창).
결과: 성공. 하드 게이트 지표 0 유지, BasePart 117,466 → 117,995 (+529).

## 1. 발견한 큰 어긋남

12개 연속 노드의 실제 차량 경로(로컬 미터)를 직선 최소제곱으로 맞추면

```
x = -7.38 + 0.11164 × (z - 24.7)      (기울기 6.37°, 잔차 RMS 0.21 m)
```

이다. 반면 기존 `SchoolWest` 정의는 `x=-11.3`, `rotationY=6.5`로 **z=5.3 지점에서 모델 중심선이 약 x=-13.5 m**, 실제 로드뷰 차량 경로는 **x=-9.7 m**였다. 즉 도로 전체가 서쪽으로 약 **3.8 m** 어긋나 있었고, 이 때문에 카메라가 실제 도로 위치에서 보면 도로가 화면 오른쪽에 쏠리고 동측 보도가 도로 자리를 차지했다.

로드뷰가 보여준 SchoolWest(학교 서측~남측 연결로)의 2026-03 상태:

- 가운데선(흰 점선) 없음. 양쪽 가장자리만 **노란 실선**.
- 학교 서쪽 어린이보호구역 구간은 **붉은 미끄럼방지 포장**(z≈-32…+78 m, 촬영 1207454963/4960/4945/4932/4929 등에서 확인), 가운데에 좁은 **회녹색 띠**.
- 양 방향 보도 연석 안쪽에 **은색 금속 보호난간**(상단·중단 레일, 약 2.3 m 간격 기둥).
- 학교 서측 담장은 콘크리트 기초 위 **흰색 피켓 펜스** (기존 모델은 흰색 통판 + 녹색 캡).
- 차도 폭은 이번 패스에서 바꾸지 않았다(기존 6.5 m 유지). 노란 가장자리선 간격과 20m 전방 시점 등으로 보아 우선순위 낮음.

## 2. 반영한 소스 변경

| 파일 | 변경 |
|---|---|
| `src/shared/Data/Streets.luau:44-60` | `SchoolWest`의 `rotationY 6.5→6.37`, `x -11.3→-7.38`; `centerLine "white-dash"→"none"`; `yellowEdgeLines=true`; `redPavementSpan={-32,78}`; `guardRailSpan={-32,78}`. |
| `src/shared/Build/Kits/Street.luau:34-37,70-100` | 새 옵션 `redPavementSpan`, `yellowEdgeLines`, `guardRailSpan`. 붉은 포장 `SchoolZonePavement`(색 184,124,116) + 중앙 회녹색 띠 `SchoolZoneCenterStrip`(127,138,133). |
| `src/shared/Build/Kits/Street.luau:223-235` | 가장자리선 색을 선택 가능하게. `centerLine=="none"`이면 중앙선 생성을 건너뜀. |
| `src/shared/Build/Kits/Street.luau:254-290` | `guardRailSpan` 구간 양쪽 보도에 `GuardRailTop/Mid/Post` 생성. 만든 부품: 상단레일 3, 중단레일 3, 기둥 96. (교차로·절단 구간은 `spans(sideCuts)`로 자동 제외) |
| `src/shared/Build/Kits/School.luau:212-270` | 서측(`si == 5`)만 흰색 피켓 펜스로 교체. 기존 `Fence` 판은 `transparency=1` 충돌 프록시로 유지, `FenceRail` 2개 + `FencePicket` 355개, 기존 녹색 `FenceCap`은 서측에서 제거. |

## 3. Studio 검증

변경 후 `Builder.build` 재실행 출력과 `Workspace.District` 속성:

- `baseParts` **117,995** (전 117,466; +529), `descendants` **141,963** (전 141,374; +589), `meshParts` 0, `stage=full`, `built=439`.
- 하드 게이트: `audit_walkCrossingRoad=0`, `audit_poleInRoad=0`, `audit_propsOnRoad=0`, `audit_lineThroughJunction=0`, `audit_seamGaps=0`.
- 부수 수치 변화: `audit_sidewalkOnRoad` 227→222, `audit_walkTrimM` 45.2→53.6, `audit_linesTrimmed` 74→69, `audit_lineTrimM` 315.5→301, `topoRoadNetCuts` 22→20. 새 정렬로 자동 트리밍이 바뀐 결과이며 악화 지표는 아니다.
- `SchoolWest` 하위: `SchoolZonePavement=1`, `SchoolZoneCenterStrip=1`, `GuardRailPost=96`, `GuardRailTop=3`, `GuardRailMid=3`, `CenterLine=0`.
- `안동강남초등학교` 하위: `FencePicket=355`, `FenceRail=2`.
- 전체 수치 원문: `data/captures/2026-12-25_roadview_align/final_state.json`.
- 카메라 `FieldOfView`는 비교 캡처용 90에서 원래 **70으로 복원**했다. 최종 캡처 때 `workspace.CurrentCamera`의 원래 위치·모드(Fixed)는 캡처 도구가 자체 복원한다.

## 4. 비교 이미지

- [로드뷰 vs 최종 Studio](../data/captures/2026-12-25_roadview_align/compare_roadview_vs_studio_schoolwest.jpg)
- [BEFORE vs AFTER](../data/captures/2026-12-25_roadview_align/compare_before_after_schoolwest.jpg)
- 로드뷰 근거: `data/observations/roadview_2026-12-25_sample_perspective.jpg` (pano 1207454948, HFOV 90°), `data/tmp/kakao_rea/view_1207454960_south.jpg`, `view_1207454963_south.jpg`, `view_1207454932_south.jpg`, `view_1207454929_south.jpg`.
- 최종 Studio 캡처: `data/captures/2026-12-25_roadview_align/pano1207454948_south_final_fov90.jpg` (같은 노드 위치·방향·HFOV 90°)
- 이전(수정 전): `data/captures/2026-12-25_roadview_align/pano1207454948_south_before.jpg`

비교 캡처 절차: pano `1207454948` WGS84 → 로컬 m(−9.735, 5.298) → studs(−34.77, 8.93, 18.92). bearing 173.4° = 방향 (sin, cos) → lookAt을 50m 앞에 둠. `screen_capture`로 Edit 뷰를 캡처했고, 비교를 위해 FOV 90으로 맞춘 뒤 원복. (`data/tmp/shot_pano1207454948_south.json`)

## 5. 이번 패스에서 하지 않은 것 / 남은 차이

- **실제 SfM/MVS·사진 텍스처는 사용하지 않았다.** 상시지침 7에 따라 이미지 관찰만 사용했다.
- 도로 노면의 추가 표시: 흰색 다이아몬드 도형, 과속방지턱(노란·흰 스트라이프), “어린이보호구역”·“30” 노면 글자, 일부 보행자 신호/표지. 현재 일부만 있고 위치·디자인은 추가 대조 필요.
- 이번 비교 그림에서 학교 서측 입면(원형창·회백색 판넬·계단 창열)이 로드뷰와 세부적으로 다르다. 이번 패스는 도로·경계·펜스까지만 다루었다.
- 서측 보도 너머의 수목·관목·가로수, 가로등·전주·배전선, 자전거 거치대, 담장 위 간판 등은 아직 로드뷰 수준으로 채우지 못했다.
- 도로명: 2026-03 교차로 푯말(1207454932 `view_..._south.jpg`)은 “강남1길”로 읽히는 반면 기존 profile 이름은 `SchoolWest → 강남5길`이다. 오래된 pass1의 `road_name_conflict`와 같은 문제로, 도로명 표기·SSoT 확정이 필요하다.
- Builder UI로 저장(`save_place`)은 호출하지 않았다. 현재 변경은 열린 Studio 데이터모델과 `src/shared` 메모리에 반영되어 있고, 사용자 검토 후 저장해야 한다.
- 이 패스의 변경은 `SchoolWest`와 그 서측 펜스에 국한된다. 나머지 990개 코어 노드에 대한 전면 재검증은 아직 안 했다.

## 6. 백업

변경 직전 원본: `data/tmp/backup_2026-12-25_before_schoolwest/{Street.luau,Streets.luau,School.luau}`.
되돌리려면 백업을 `src/shared/...`의 원래 위치로 복사하고 `scripts/studio_sync.py --files ... --build`를 다시 실행한다.
