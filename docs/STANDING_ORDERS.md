# 상시 지침 (Standing Orders)

발효: 2026-10-23. 사용자가 직접 폐기하기 전까지 모든 작업에 적용된다.

1. **최대 병렬 개발이 기본이다.** 서로 겹치지 않는 작업은 항상 병렬 서브에이전트로 나눈다.
   새 파일 단위로 분할하고, 단일 진실 공급원(Builder 배선, Blocks 병합)은 메인만 만진다.
2. **모든 작업은 Studio에 실시간으로 보인다.** Rojo serve 유지 + `execute_luau`로
   Edit 모드 빌드 + `screen_capture`로 확인. 말로만 "됐다"고 하지 않는다.
3. **밑그림은 위성, 수정은 로드뷰, 장면 단위 스캔.** waypoint 하나씩 캡처→채점→수정→재촬영.
   한 장면이 끝나야 다음 장면으로 간다. 회귀(기존 점수 하락) 0건을 gate로 한다.
4. **스킬은 개발과 함께 추가·진화한다.** 같은 실수가 2회 반복되면 스킬 체크리스트로 승격,
   성공 패턴은 예시로 추가. 스킬 변경 후 waypoint 점수가 떨어지면 롤백.
5. **종료 조건:** 전 waypoint 95% + 랜드마크 100% + 회귀 0건. 그 전까지 루프는 멈추지 않는다.
6. **좌표계:** 원점=학교 정문 중앙, +X=동, +Z=남, 단위 미터. 파트 생성은 Geometry 모듈만 사용.
7. **로드뷰 이미지를 텍스처로 굽지 않는다.** 보면서 형상·비율·색을 관찰해 모델링만 한다.
   간판은 텍스트로만 표기하고 로고 이미지는 사용하지 않는다.
8. **데이터 상태 정직 표기:** `verified=false`는 추정치라는 뜻. 확인된 것만 true로 바꾼다.
9. **VWorld 키 상태 (2026-12-16 갱신):** 키가 정상 동작함(안동 데이터 워커 확인). 10/23 `INCORRECT_KEY` 기록은 폐기.
   키 자체는 문서에 적지 않고 스크립트 설정에서만 읽는다.
10. **Roblox skill + MCP 적극 사용 (상시 명령):** Studio 내장 `rbx-*` 스킬과 MCP 도구
    (`roblox_studio` 28종 + `conduit` 20종)를 매 작업에 우선 사용한다. 필요한 스킬·도구가
    없으면 새로 추가해서 사용하고, 그 과정을 스킬 파일로 기록한다.
11. **전부 만든 뒤 사용자 검토, 무한루프 (상시 명령):** 한 사이클 분량을 다 만들면
    사용자 검토를 받고, 수정→확인→개발 루프를 무한 반복한다. 검토 없이 다음 사이클로
    넘어가지 않는다. (기록일: 2026-10-23, 사용자 직접 지시)
12. **시각 품질 바 (2026-12-16 상향, 사용자 직접 지시 — 2026-10-24 "박스 모델링 유지" 기준 폐기):**
    목표는 "실제 거리를 거의 그대로 재현한 GTA급 실사". 우선순위
    ① 로드뷰 충실도(비례·색·간판·가로시설물이 실제와 일치) → ② GTA식 사실감
    (Future 조명·그림자, MaterialVariant/SurfaceAppearance PBR 재질, 반사 유리, 젖은 느낌 아스팔트,
    Atmosphere·Bloom·ColorCorrection·SunRays·약한 DepthOfField 후처리, 시간대 프리셋, 촘촘한 소품)
    → ③ 이후 패스에서 이동 차량·보행자.
    허용: 창틀·난간·발코니·옥상 설비 등 입체 키트, MaterialVariant/SurfaceAppearance, MeshPart,
    Roblox Studio AI 생성 재질(generate_material, 계정 소유 자산), CC0 텍스처(라이선스 기록 필수).
    유지: 7번(로드뷰 이미지를 텍스처로 굽지 않음, 간판은 텍스트), 6번 좌표계, 8번 정직 표기.
    미검증 건물에 가짜 상호 금지(빈 간판판으로 둔다). 간판은 도로에 면한 파사드에만.
    성능 예산: District 파트 120k~180k, StreamingEnabled + 모델 LOD 사용.

기준 좌표: 안동강남초등학교 36.549777, 128.731262 (동측 정문: X=+104.8m, Z=+4.7m, 강남1길 본선: X=+114.9m).
13. **병렬 소유권 규칙 (2026-12-16):** 통합자(integrator) 1명이 단일 진실 공급원이다.
    Builder 배선·Blocks 병합·ExteriorPbr·Materials·Config·기존 Build 모듈·default.project.json·
    Lighting·STANDING_ORDERS.md 수정과 Studio 조작은 통합자만 한다. 다른 워커는 **새 파일만** 만든다
    (Kits: `Build/Kits/{WindowKit,BalconyKit,RoofKit,RooftopEquipment,FacadeTrim}.luau`,
    Streetscape: `Build/Streetscape/*.luau`, 안동 데이터: `Data/Andong/*.luau`·`scripts/andong_*`,
    로드뷰 관측: `data/observations/roadview_2026-12-16*.json`). 통합자는 워커 파일을 배선만 하고
    API 불일치는 고치지 않고 `docs/integration.md`에 보고한다.
14. **실제 앱 제어 + 단계별 확인 (2026-12-16, 사용자 직접 지시):** 이미 열려 있는 Studio 창 하나만 쓴다
    (새 창·새 인스턴스 금지). 변경마다 Studio에서 리빌드 → screen_capture → 직접 보고 확인 → 다음 단계.
    캡처 로그는 `data/captures/YYYY-MM-DD_log/`. 캡처로 확인하지 않은 것은 "완료"라고 하지 않는다.
    동기화: `py -3 scripts/studio_sync.py --changed --build` (Studio MCP, 통합자 전용).
