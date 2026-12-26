---
name: roblox-latest-tech
description: 2026년 말 기준 Roblox 최신 렌더링·재질·스트리밍 기술을 ro(안동 디지털 트윈)에 적용하는 체크리스트
---

# Roblox 최신 기술 적용 (2026-12 기준)

상세 근거·출처·날짜는 `docs/roblox_tech_2026.md` 참조. 여기서는 작업할 때 지킬 규칙만 적는다.

## 0. 공통 원칙
- 로드뷰 사진은 관찰용이다. 텍스처·데칼·AI 생성 참조 이미지로 올리지 않는다(상시 지침 7). 간판은 텍스트로만.
- 새 기술은 한 번에 하나씩 적용하고, 같은 waypoint·같은 카메라로 전후 `screen_capture`를 남겨 비교한다.
- [예정]/[EA] 기능(ColorCorrection LUT, Realistic Light Attenuation, Coat/Occlusion, SDF 지형)은 정식 공개 전까지 의존하지 않는다. EA는 Team Create·Roblox 저장이 막힌다.
- 다른 앱·창을 열지 않는다. 열려 있는 Studio 창만 쓴다.

## 1. 조명 [Lighting]
- `Lighting.Technology`는 deprecated. `Lighting.LightingStyle = Enum.LightingStyle.Realistic`, `Lighting.PrioritizeLightingQuality = true`를 코드로 명시한다.
- `GlobalShadows = true`, `ShadowSoftness`는 맑은 날 낮게(약 0.1~0.25), 흐린 날 높게.
- `EnvironmentSpecularScale`는 유리·새시·젖은 노면 반사를 위해 0.9~1.0부터 시험한다(현재 0.6).
- `Atmosphere.StartDistance`(2026-12-09 추가): 100~250 정도로 가까운 거리·간판은 선명하게, 먼 산만 흐리게.
- `AmbientOcclusionIntensity` 기본 1 유지. 창틀·연석 접지 그림자가 사실감을 준다.
- 후처리는 절제: Bloom은 Threshold 높게, DepthOfField는 기본 끔(원경 산세 보존).
- 시간대 프리셋에 ShadowSoftness·StartDistance·Clouds.Cover를 함께 보간한다.

## 2. 재질 [Materials]
- 먼저 기본 PBR 재질을 제대로 배정한다: Asphalt, Pavement, Concrete, Brick, CeramicTiles, ClayRoofTiles, Metal, Glass, Wood 등. SmoothPlastic 민무늬 금지.
- 더 한국적인 질감은 `MaterialVariant`(타일 PBR)로 만든다. Builder 시작 시 `MaterialService`에 코드로 생성하고, 파트의 `Material` = variant의 `BaseMaterial`, `MaterialVariant` = 이름.
- `StudsPerTile`은 실제 규격으로 맞춘다(예: 보도블록 한 장 약 0.2 m 기준).
- `ExteriorPbr` 후처리와 충돌 방지: 새 재질을 적용한 파트는 이름 규칙이나 태그로 보호하고, 색 PULL(0.55)로 건물별 색 차이가 죽지 않게 한다. 나뭇잎·줄기·흙이 콘크리트로 바뀌지 않게 한다.
- 면 위 디테일(맨홀, 배수구, 얼룩, 균열)은 PBR `Decal`(Normal/Roughness/Metalness 맵 지원)로 붙인다. 파트를 늘리지 않는다.
- 야간 발광은 Emissive Mask(SurfaceAppearance/MaterialVariant/Decal) 또는 Neon + Bloom. Emissive는 주변을 비추지 않는다.
- 유리: Glass 재질 + Reflectance. 1층 상가는 반투명(내부 보임), 위층은 낮은 투명도. 모바일은 굴절 없음. 반투명 유리를 겹치지 않는다.
- 젖은 노면: 같은 재질의 저roughness "젖은" MaterialVariant를 비/비 온 뒤 프리셋에서 교체한다.

## 3. 메시·생성 [Kits][Streetscape]
- 반복 소품(전봇대, 가로등, 실외기, 난간)은 한 번 만든 뒤 복제한다. 같은 메시 ID를 유지해야 인스턴싱된다.
- 파트 소품을 메시로 굽는 방법: 재질별 Union → Export Selection → 재임포트(인스턴스·드로우콜 감소).
- `EditableMesh`는 Studio/플러그인에서 형태를 만든 뒤 정적 콘텐츠로 저장하는 용도로만. 런타임 편집은 메모리 예산이 빡빡하다.
- AI 생성(`generate_material`, `generate_mesh`)은 후보 제작용. 결과는 로드뷰 관찰과 비교해 채택 여부를 정한다. 텍스트 설명만 입력한다.
- 소품 MeshPart는 `RenderFidelity = Automatic`, 장식은 `CanCollide = false`, 충돌은 Box.

## 4. 스트리밍·성능 [Data/streaming]
- 건물 1동 = Model 하나(Atomic), 가까운 건물끼리만 묶는다.
- 작은 디테일·먼 부품은 `CastShadow = false`.
- **ro는 서버 시작 시 런타임으로 빌드**한다. SLIM은 런타임 생성 모델의 LOD를 만들지 않으므로, SLIM을 쓰려면 빌드 결과를 Edit 모드에 베이크하고 Roblox에 저장 + Team Create + StreamingEnabled가 필요하다.
- 거리별 디테일 단계: 가까움 = 창틀·난간 살까지, 중간 = 창 판, 멀리 = 외벽·창 패턴만.
- 성능 확인: Ctrl+Shift+F2 렌더 통계(드로우콜·삼각형), MicroProfiler. 커뮤니티 참고치(2024, 모바일): 화면 안 50만 삼각형, 500 드로우콜.

## 5. 기록
- 적용한 값, 캡처 경로, 점수 변화를 이 스킬 아래에 누적한다. 점수가 떨어지면 되돌린다.
