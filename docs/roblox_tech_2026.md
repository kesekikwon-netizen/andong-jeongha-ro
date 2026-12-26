# Roblox 최신 기술 & 실사 도시 제작 기법 (2026-12 기준)

작성: 2026-12-16 (KST) · 대상: ro (안동 강남동·안동 시내 디지털 트윈)
목표: GTA6급 실사감, 실제 거리 거의 그대로 재현. 로드뷰 사진은 **보면서 모델링만** 하고 텍스처로 굽지 않는다(상시 지침 7).

상태 표기: **[확인]** 공식 문서/공지에서 직접 확인 · **[예정]** 도입됐지만 아직 전체 공개 전(Pending) · **[EA]** 얼리 액세스(신청 필요, 저장/게시 제한) · **[미확인]** 확인 못 함
적용 대상 태그: **[Kits]** 건물 키트 · **[Streetscape]** 거리 시설 · **[Materials]** ExteriorPbr/MaterialSpecs · **[Lighting]** 조명·후처리·낮밤 · **[Data/streaming]** 데이터·스트리밍·성능

---

## 0. 먼저 알아야 할 ro의 구조적 제약 (코드 확인, 2026-12-16)

- 월드는 **서버 시작 시 `Builder.build()`가 런타임에 생성**한다(`src/server/init.server.luau`).
- **SLIM은 런타임 생성 모델에는 LOD를 만들지 않는다**("Models generated at runtime (SLIM only generates LODs for models present at edit time)"). [확인] → SLIM을 쓰려면 빌드 결과를 Edit 모드에서 저장(베이크)해야 한다. 자세한 건 5장.
- `default.project.json`에는 MaterialService·Lighting·Workspace가 매핑돼 있지 않다 → MaterialVariant는 **Builder가 시작할 때 코드로 생성**하는 방식이 안전하다(Rojo 동기화와 충돌 없음).
- `ExteriorPbr.luau`는 이름 규칙에 없는 파트를 전부 `concrete_warm`으로 바꾸고(나뭇잎·줄기·흙 포함), 색을 스펙색 쪽으로 55% 끌어당긴다(`PULL = 0.55`). 새 재질 체계를 넣을 때 이 후처리와 충돌하지 않게 **태그/이름으로 보호**해야 한다.
- `Lighting.Presets.setupBase()`는 EnvironmentDiffuseScale 0.65, EnvironmentSpecularScale 0.6, GeographicLatitude 36.55를 쓴다. `LightingStyle`은 코드에서 설정하지 않는다(Studio 설정값에 의존) → 캡처로 현재 값을 확인할 것.

---

## 1. 조명 · 그림자 · 대기 · 후처리

| 항목 | 내용 | 날짜/상태 | 적용 대상 |
|---|---|---|---|
| Unified Lighting | 옛 `Lighting.Technology`는 **deprecated**. 대신 `Lighting.LightingStyle`(Realistic/Soft) + `Lighting.PrioritizeLightingQuality`. Future = Realistic + 품질 우선. | 2025-01-21 전체 적용 [확인] | [Lighting] Realistic + PrioritizeLightingQuality=true로 코드에서 명시 |
| ShadowSoftness | Realistic일 때만 유효, 0(딱딱)~1(부드러움). 맑은 날 0.1~0.25, 흐린 날 0.5+ 권장(권장값은 제안) | [확인] | [Lighting] 시간대 프리셋에 포함 |
| EnvironmentSpecularScale / DiffuseScale | 1에 가까울수록 매끈한 표면·금속이 하늘을 잘 반사. 유리·젖은 아스팔트·새시 반사의 핵심 | [확인] | [Lighting] 현재 0.6 → 0.9~1.0 시험, 캡처 비교 |
| AmbientOcclusionIntensity | 화면 공간 AO 강도 0~1(기본 1). 0이면 끔 | 748 릴리스 노트, Studio 상태 [확인: 속성 존재] | [Lighting] 기본 1 유지. 모서리·창틀 접지 그림자 |
| Atmosphere.StartDistance | 카메라에서 지정 거리까지는 안개를 시작하지 않음. 기본 0. 성능 비용 없음 | 2026-12-09 발표 [확인] | [Lighting] 100~250 정도로 가까운 거리·간판은 선명, 먼 산·아파트만 흐리게 |
| Atmosphere Density/Offset/Haze/Glare/Color/Decay | 원근감·지평선 처리 | [확인] | [Lighting] 기존 프리셋 유지, StartDistance만 추가 |
| ColorGradingEffect | TonemapperPreset Default / Retro | [확인] | [Lighting] Default 유지 |
| ColorCorrectionEffect LUT | `ColorLutContent`(1024x32 LUT) + `ColorLutIntensity`, EditableImage도 허용 | 748 릴리스 노트 **[예정]** | [Lighting] 공개되면 시간대별 색보정에 사용. 지금은 ColorCorrection으로 대체 |
| Realistic Light Attenuation | 빛의 거리 감쇠를 현실적으로 | 748 **[예정]** | [Lighting] 공개 후 가로등·실내등 재조정 |
| 광원 Range | Point/Spot/SurfaceLight 최대 Range는 항상 120 studs | [확인] | [Lighting] 가로등 배치 간격 설계 시 참고 |
| Sky / 동적 구름 | Sky 6면, 해·달·별. `Clouds`는 Terrain 아래에 두면 렌더, Cover/Density/Color, GlobalWind로 이동 | [확인] | [Lighting] 구름 Cover를 시간대·날씨 프리셋에 연결 |
| RDC26 예고 | 저사양에서도 최소 드로우 거리 500 studs(기존 200) — Late 2026 | 2026-09-11 발표, 적용 여부 [미확인] | [Data/streaming] 먼 배경 디테일 계획 시 참고 |

출처:
- https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512 (2025-01-21)
- https://create.roblox.com/docs/environment/lighting (문서 갱신 2026-12-15)
- https://create.roblox.com/docs/reference/engine/classes/Lighting
- https://devforum.roblox.com/t/atmosphere-fog-can-now-start-away-from-the-camera/5025106 (2026-12-09)
- https://create.roblox.com/docs/environment/post-processing-effects
- https://create.roblox.com/docs/environment/skybox , https://create.roblox.com/docs/environment/clouds
- https://devforum.roblox.com/t/release-notes-for-748/4994771 (2026-11-17) · https://create.roblox.com/docs/updates/pending (갱신 2026-12-15)
- https://devforum.roblox.com/t/rdc26-what-we-announced/4865880 (2026-09-11)

---

## 2. PBR 재질 (SurfaceAppearance · MaterialVariant · Decal PBR)

| 항목 | 내용 | 상태 | 적용 대상 |
|---|---|---|---|
| MaterialVariant | 반복(타일) PBR 재질. Color/Normal/Roughness/Metalness 맵 + StudsPerTile + MaterialPattern. 파트·메시·지형에 적용. `BasePart.Material`과 variant의 `BaseMaterial`이 일치해야 적용됨 | [확인] | [Materials] 아스팔트, 보도블록, 콘크리트, 적벽돌, 외벽 타일, 기와, 골강판 등을 자체 제작 PBR 타일로. 파트 색(Color3)은 그대로 곱해지므로 건물별 색 차이는 유지 |
| MaterialVariant = 파트에도 적용 | MaterialVariant는 MeshPart뿐 아니라 일반 Part에도 적용된다 → **메시 없이 박스 파트에 바로 질감** | [확인] | [Kits][Materials] 현재 파트 기반 구조 그대로 PBR 적용 가능 |
| SurfaceAppearance | 메시 UV에 맞춘 PBR(특정 메시 전용). AlphaMode: Opaque / Overlay(기본) / Transparency / TintMask | [확인] | [Kits] 반복 소품 메시(에어컨 실외기, 난간, 전봇대) |
| MaterialVariant AlphaMode | MaterialVariant의 알파 모드는 베타 | [예정/베타] | [Materials] 쓰지 않음 |
| Emissive Mask | SurfaceAppearance·MaterialVariant·TerrainDetail의 발광 마스크(흑백 1채널, 색은 ColorMap+EmissiveTint). 주변으로 빛을 비추지는 않음(Neon과 같은 방식) | 2026-02-12 전체 공개 [확인] | [Kits][Lighting] 야간 간판·창문 불빛 |
| Decal/Texture PBR | Decal에 Normal/Roughness/Metalness/Emissive 맵, UVOffset/UVScale/ZIndex. "normal, roughness, metalness, emissive 중 하나를 지정하면 PBR 표면이 된다" | 속성 문서에 존재 [확인], 정확한 공개일 [미확인] | [Streetscape][Kits] 파트 하나 추가 없이 맨홀·배수구·얼룩·균열·차선 마모를 **면 위에 덧붙이는 디테일** |
| Decal Emissive | Decal.EmissiveMaskContent/Strength/Tint | 릴리스 노트 등재 [확인] | [Kits] 야간 간판 글자 발광 |
| ResampleMode | Decal/Texture/SurfaceAppearance 픽셀 아트용 Pixelated | 2026-11-24 [확인] | 해당 없음(실사 목표) |
| Texture streaming | 거리·화면 점유에 따라 텍스처 해상도를 자동 조절. 아틀라스보다 개별 텍스처 권장 | [확인] | [Materials] 재질별 개별 타일 텍스처 |
| 텍스처 해상도 | 최대 4096 지원 문구와 "최대 1024" 문구가 문서 안에 같이 있음 → 업로드 한도 [미확인]. 기본 재질은 8x8 stud에 1024 | [미확인] | [Materials] 타일 512~1024로 시작 |
| 유리 | Glass 재질은 중간 이상 품질에서 반사 + 원근 왜곡. **모바일은 굴절 미지원**. Glass 뒤의 반투명 파트는 보이지 않음. BasePart.Reflectance = 하늘을 반사하는 정도 | [확인] | [Kits] 1층 상가 유리는 반투명(내부 보이게), 위층·커튼월은 낮은 투명도 + Reflectance |
| 재질 확장(Coat 등) | SurfaceAppearance에 Coat(투명 광택층: Weight/Roughness/Darkening), Occlusion 맵, MicroOcclusion, Roughness/Metalness 직접 지정, SpecularWeight | 2026-12-11 **[EA]** — Team Create·Roblox 저장 불가 | [Materials] **지금은 도입하지 않음**(ro는 Studio 실시간 작업·게시 필요). 정식 출시 후 젖은 노면·차 도장에 검토 |

출처:
- https://create.roblox.com/docs/parts/materials
- https://create.roblox.com/docs/art/modeling/surface-appearance
- https://create.roblox.com/docs/reference/engine/classes/MaterialVariant
- https://create.roblox.com/docs/reference/engine/classes/Decal
- https://devforum.roblox.com/t/emissive-masks-are-now-live-for-published-experiences/4357705 (2026-02-12)
- https://create.roblox.com/docs/parts/textures-decals
- https://create.roblox.com/docs/art/modeling/texture-specifications
- https://devforum.roblox.com/t/early-access-build-richer-more-believable-materials-coat-occlusion-and-new-surface-controls/5027583 (2026-12-11)
- https://devforum.roblox.com/t/how-to-make-surfaces-appear-wet-material-pack-incl/2476461 (2023-07-19, 커뮤니티)

---

## 3. 메시 · EditableMesh/Image · AI 생성 · 임포트

| 항목 | 내용 | 상태 | 적용 대상 |
|---|---|---|---|
| EditableMesh / EditableImage | 런타임 메시·이미지 생성/편집. 게시 게임에서는 "Mesh/Image APIs" 허용 필요. 클라이언트 메모리 예산이 빡빡함. 고정되면 `CreateDataModelContentAsync`로 정적 콘텐츠로 바꿔 메모리 절약 | [확인]; 배치 API 정식 2026-08-06 | [Kits] 경사 지붕·계단식 옹벽처럼 파트로 어려운 형태를 **Studio/플러그인에서 만들어 정적 메시로 저장**하는 용도. 런타임 사용은 피함 |
| MeshPart LOD | RenderFidelity Automatic: 250 stud 미만 최고, 250~500 중간, 500 이상 최저 | [확인] | [Data/streaming] 소품 메시는 Automatic |
| 충돌 | 장식 소품은 CanCollide=false + Box 충돌로 메모리 절약 | [확인] | [Streetscape] |
| 메시 임포트 | .fbx, .gltf, .obj. fbx/gltf는 PBR 지원 | [확인] | [Kits] Blender 제작 소품 |
| Reimport | 기존 메시 재가져오기 | [확인] | [Kits] |
| AI 메시 생성 | Assistant `/generate`, MCP `generate_mesh`: 텍스트→텍스처 입힌 메시, 바운딩 박스·최대 삼각형 수(기본 10000) 지정, 일괄 생성 | 2026-03-19 [확인] | [Streetscape] 가로수·화분·소화전 등 **반복 소품 후보**. 단, 결과가 들쭉날쭉하므로 로드뷰 관찰과 비교해 채택 |
| AI 재질 생성 | MCP `generate_material`: 텍스트→MaterialVariant | 2026-03-19 [확인] | [Materials] 한국 보도블록·아스팔트·외벽 타일 후보 생성 → 직접 확인 후 채택 |
| AI 텍스처 생성/분할 | 메시 텍스처 재생성, `/segment_mesh`, 참조 이미지 입력 | 2026-09-23 [확인] | 로드뷰 사진을 참조 이미지로 넣는 것은 지침 7 취지에 어긋날 수 있음 → **텍스트 설명만 사용** |
| 프로시저럴 모델 | `ProceduralModel` + 생성 모듈 `OnGenerate`, 속성 바꾸면 재생성. MCP `generate_procedural_model`(프리미티브 기반, 참조 이미지 가능) | 정식 2026-05-18 [확인] | [Kits] 창문·발코니 같은 파라메트릭 부품 실험용. ro는 이미 코드 생성 방식이므로 필수 아님 |
| 장면 생성 | `/generate_scene`: 이미지/텍스트→편집 가능한 장면 | 베타 2026-10-30 [확인] | 실측 좌표가 필요한 ro에는 부적합 |
| 새 프리미티브 | Cone, Capsule, Disc, 둥근 모서리 파트 | RDC26 Late 2026 예고, PartType enum에는 아직 5종뿐 → **[미확인/미출시]** | [Streetscape] 출시되면 볼라드·가로등 기둥 |

출처:
- https://create.roblox.com/docs/reference/engine/classes/EditableMesh , https://create.roblox.com/docs/reference/engine/classes/EditableImage
- https://devforum.roblox.com/t/full-release-editablemesh-batching-apis-parallel-queries/4779401 (2026-08-06)
- https://create.roblox.com/docs/parts/meshes , https://create.roblox.com/docs/studio/importer
- https://devforum.roblox.com/t/assistant-updates-mesh-generation-new-mcp-server-tools-screenshot-tool-and-more/4527258 (2026-03-19)
- https://devforum.roblox.com/t/introducing-new-texture-generation-tools-segment-any-mesh-and-image-previews/4890084 (2026-09-23)
- https://devforum.roblox.com/t/full-release-procedural-models-build-parametrized-3d-models-with-code-or-ai/4642542 (2026-05-18)
- https://devforum.roblox.com/t/introducing-scene-generation-prototype-scenes-faster/4966611 (2026-10-30)

---

## 4. Studio MCP · Assistant (작업 자동화)

- Studio MCP 도구(문서 갱신 2026-12-15): `execute_luau`, `screen_capture`(카메라 위치·시선 지정 가능, 플레이 중 동영상 녹화 가능), `search_game_tree`, `inspect_instance`, `generate_mesh`, `generate_material`, `generate_procedural_model`, `search_asset`, `insert_asset`, `upload_image`, `subagent`(explore/playtest), `character_navigation`, 입력 시뮬레이션, `list_roblox_studios` 등. 모든 호출에 `studio_id` 필요. [확인]
- 외부 MCP 클라이언트는 Assistant 플러그인을 열지 않아도 연결 가능(pending 목록). [확인]
- 2026-12-03: Open Cloud 접근 확대. [확인]
- 주의: `upload_image`나 참조 이미지 기능에 **로드뷰 캡처를 올리지 않는다**(지침 7).
- 적용 대상: 통합 담당(Studio 제어). waypoint별 같은 카메라 위치·각도로 `screen_capture` → 전후 비교.

출처: https://create.roblox.com/docs/studio/mcp · https://devforum.roblox.com/t/studio-mcp-server-updates-more-open-cloud-access-and-avatar-item-validation/5014640 (2026-12-03)

---

## 5. 스트리밍 · LOD · 성능

| 항목 | 내용 | 상태 | 적용 대상 |
|---|---|---|---|
| StreamingEnabled | Workspace 속성, 스크립트로 못 바꿈. 권장: ModelStreamingBehavior=Improved, StreamingIntegrityMode=PauseOutsideLoadedArea, StreamingMinRadius 기본 64 | [확인] | [Data/streaming] |
| 모델 스트리밍 모드 | Nonatomic / Atomic / Persistent / PersistentPerPlayer. Persistent 남용 금지 | [확인] | [Data/streaming] 건물 1동 = Model(Atomic) |
| LOD | ModelLevelOfDetail: Automatic(=Disabled), StreamingMesh(저해상 단색 임포스터, 텍스처 없음), Disabled, **SLIM** | [확인] | [Data/streaming] |
| SLIM | 클라우드 변환으로 합성 메시 + 다중 LOD. 스트리밍 아웃된 먼 건물도 원래 모습에 가깝게 보임. 조건: StreamingEnabled, **Roblox에 저장된 플레이스(로컬 rbxl 불가)**, Team Create. 정적·Anchored 모델만. **런타임 생성 모델 제외**. 수천 개 개별 SLIM보다 가까운 모델을 묶어 적은 수의 SLIM 모델로 | 클라이언트 베타 2025-10-30, 모든 플랫폼 2025-12-09. 정식 출시 여부 [미확인] | [Data/streaming] 안동 시내 확장 시 필요. 런타임 빌드를 Edit 모드에 베이크해야 가능 |
| SLIM 아바타 | Workspace.EnableSLIMAvatars. NPC는 제외 | [확인] | 군중 NPC에는 효과 없음 |
| SLIM 디버그 | SlimTintMode(데이터모델 상태/변환 상태/LOD) | 2026-10-09 [확인] | [Data/streaming] |
| Frustum Streaming | 카메라 시야 방향으로 스트리밍 반경 밖까지 로드. Player.FrustumStreaming | [확인] | [Data/streaming] 높은 곳·원거리 시점 |
| Predictive Streaming | 곧 필요할 지역을 미리 로드 | [확인] | [Data/streaming] |
| 인스턴싱 | 같은 MeshContent(+같은 SurfaceAppearance/Texture/Material)는 한 드로우콜로 묶임. 기본 파트도 내부적으로 메시처럼 묶임. Decal/Texture/Particle은 잘 묶이지 않음 | [확인] | [Kits][Streetscape] 소품은 한 번 만들고 복제, 같은 메시 ID 유지 |
| 그림자 비용 | 작은 디테일·먼 부품은 CastShadow=false. 그림자 있는 광원 수 제한 | [확인] | [Kits] 창살·난간 살 등 |
| 투명 겹침 | 반투명 파트가 겹치면 오버드로 | [확인] | [Kits] 유리 이중 겹침 금지 |
| 예산 참고치(커뮤니티, 2024) | 화면 안 삼각형 50만, 드로우콜 500, 클라이언트 메모리 1.3GB 이하(모바일 기준) | 2024-08-20 | [Data/streaming] 기준선으로만 |

출처:
- https://create.roblox.com/docs/workspace/streaming
- https://create.roblox.com/docs/workspace/streaming/slim
- https://create.roblox.com/docs/reference/engine/enums/ModelLevelOfDetail
- https://devforum.roblox.com/t/client-beta-introducing-scalable-lightweight-interactive-models-slim/4034709 (2025-10-30)
- https://devforum.roblox.com/t/slim-debug-tints-in-studio-and-roblox-player/4924019 (2026-10-09)
- https://create.roblox.com/docs/workspace/streaming/frustum
- https://create.roblox.com/docs/performance-optimization/improve
- https://devforum.roblox.com/t/real-world-building-and-scripting-optimization-for-roblox/3127146 (2024-08-20)

---

## 6. 지형 · 물

- 지형 복셀 4x4x4 studs, 높이맵/컬러맵 임포트 가능. 물: WaterColor, WaterReflectance, WaterTransparency 등. [확인]
- 커스텀 지형 재질: 슬롯 64개 중 기본 21개, 최대 41개 커스텀. [확인]
- 새 지형(SDF, Virtual Texturing, 지형 투영 데칼): 2026-12-02 **[EA]**. 투영 데칼·스플라인 정식은 Mid 2027 예정. → 지금은 도입하지 않음.
- 적용 대상: [Data/streaming][Streetscape] 낙동강·배경 산. 시가지 도로는 파트 + MaterialVariant가 더 정확.

출처: https://create.roblox.com/docs/parts/terrain · https://create.roblox.com/docs/parts/custom-terrain-materials · https://devforum.roblox.com/t/create-expansive-immersive-worlds-signed-distance-fields-virtual-texturing-and-projected-decals/5012799 (2026-12-02)

---

## 7. 유리 · 반사 · 젖은 노면 · 낮밤 · 군중/교통

- **유리**: Glass 재질(반사+왜곡, 모바일 굴절 없음), Reflectance, EnvironmentSpecularScale. 커뮤니티 팁: 유리 투명도 0.3~0.5, 뒤에 실내/배경이 있어야 창이 살아남. [확인: 엔진 동작] / 커뮤니티 2020
- **진짜 평면 반사는 없음**: 로블록스에는 화면 공간 반사(SSR)·평면 반사 기능이 문서상 확인되지 않음 [미확인]. 반사 = 환경(하늘) 반사 + Reflectance.
- **젖은 노면**: 커뮤니티 방식 = 같은 재질의 "젖은" MaterialVariant를 만들고 **roughness를 낮춰** 반사를 키움. 금속은 효과가 약함. (2023 튜토리얼) → 비 오는 날/비 온 뒤 프리셋에서 도로·보도 MaterialVariant를 젖은 버전으로 교체. Coat.Darkening(젖은 느낌)은 [EA].
- **낮밤**: DayCycle(서버 ClockTime) + Presets 보간 + NightLights(가로등, 창 38% 점등)가 이미 있음. 추가 여지: 시간대별 ShadowSoftness·StartDistance·구름, 야간 간판 Emissive.
- **군중/교통**: ro의 `Traffic.luau`는 클라이언트 장식용 차량·보행자(서버 시각 기준 동기). RDC26 "NPC Dynamic Behavior(프롬프트로 NPC 행동)" Late 2026 [미확인: 출시 여부]. 차량은 GenerationService Car5 스키마로 생성 가능하지만 실사 한국 차종과는 거리 있음.
- 적용 대상: 유리 [Kits], 젖은 노면 [Materials][Streetscape][Lighting], 낮밤 [Lighting], 교통 [Data/streaming]/Traffic.

출처: https://create.roblox.com/docs/reference/engine/classes/BasePart · https://devforum.roblox.com/t/what-is-your-best-tactic-for-making-semi-realistic-or-realistic-windows/568409 (2020-05-11) · https://create.roblox.com/docs/parts/model-generation

---

## 8. 실사 도시 제작자들이 쓰는 방식

1. **키트배싱 + 재사용 메시**: 같은 meshId·재질을 반복 사용하면 인스턴싱으로 드로우콜이 거의 늘지 않는다. 모따기한 보도 모서리, 난간, 모따기 큐브 같은 범용 메시를 만들어 늘려 쓴다. (MrChickenRocket, 2024-08-20)
2. **파트 모델을 메시로 굽기**: 재질별로 Union → Export Selection → 재임포트. 예시에서 집 1채가 100+ 인스턴스/12 드로우콜 → 6 메시/6 드로우콜, 서로 인스턴싱됨. → ro의 반복 소품(전봇대, 가로등, 실외기, 난간)에 적용 후보.
3. **타일 텍스처 = MaterialVariant, 트림 시트 = SurfaceAppearance**: 공식 환경 아트 커리큘럼의 에셋 라이브러리 방식. 트림 시트는 UV를 띠 모양 텍스처에 맞춘 메시가 필요하므로, 파트 기반인 ro에서는 **MaterialVariant 타일 + PBR Decal**이 먼저다.
4. **그림자 정리**: 작은 디테일 CastShadow 끄기, 그림자 있는 추가 광원은 절제.
5. **아시아 거리의 사실감 요소**(Tokyo 가이드, 2025-08-04): 지상 전선·전봇대, 좁은 골목, 건물마다 다른 시대·주인에 따른 외관 차이, 간판(세로·가로·돌출·백라이트), 자판기·자전거 거치대·쓰레기 배출 공간. "하나의 디자인 언어가 지배하지 않는 다양성"이 사실감을 만든다. → 모든 건물을 평균색으로 맞추는 현재 ExteriorPbr 방향과 반대.
6. **한국 거리 사례**: "Seoul Streets"(Keystone Games) 로비 — 네온 서울 거리, 낮/밤 두 가지 조명 버전. 제작 기법 설명은 없음(사례 소개만) [미확인: 기법]. "Seoul • SHOWCASE" 체험 존재, 기법 자료 없음 [미확인].

출처:
- https://devforum.roblox.com/t/real-world-building-and-scripting-optimization-for-roblox/3127146 (2024-08-20)
- https://create.roblox.com/docs/tutorials/curriculums/environmental-art/assemble-an-asset-library
- https://devforum.roblox.com/t/creating-a-realistic-city-tokyo-edition/3859433 (2025-08-04)
- https://keystonegames.us/portfolio/seoul-streets (날짜 없음)

---

## 9. 지금 도입할 기법 Top 10 (시각 효과 대비 비용 순)

| 순위 | 기법 | 효과 | 비용 | ro 적용 방법 | 적용 대상 |
|---|---|---|---|---|---|
| 1 | ExteriorPbr 과보정 수정 | 매우 큼 | 매우 낮음 | 자연물·도로·유리 등 이름 규칙 추가, PULL 0.55 → 0.15~0.25 또는 키트가 지정한 색 보존. 건물별 색 차이 회복 | [Materials] |
| 2 | LightingStyle Realistic + 반사 강화 + Atmosphere.StartDistance | 큼 | 매우 낮음 | Presets.setupBase에서 LightingStyle=Realistic, PrioritizeLightingQuality=true, EnvironmentSpecularScale≈1, StartDistance 100~250 | [Lighting] |
| 3 | 기본 PBR 재질 제대로 쓰기 | 큼 | 낮음 | 아스팔트=Asphalt, 보도=Pavement/Concrete, 벽돌=Brick, 기와=ClayRoofTiles, 외벽 타일=CeramicTiles 등. SmoothPlastic 민무늬 제거 | [Materials][Kits][Streetscape] |
| 4 | 자체 PBR MaterialVariant 타일 | 매우 큼 | 중간 | Builder 시작 시 MaterialService에 한국형 타일(보도블록, 아스팔트, 외벽 타일, 콘크리트, 드라이비트) 생성, StudsPerTile을 실제 규격(보도블록 약 0.2m 등)에 맞춤. generate_material은 후보용 | [Materials] |
| 5 | 창문 입체 키트(창틀·창살·창턱·유리) | 매우 큼 | 중간 | 가까운 거리·1~3층 위주로 창틀 돌출 0.05~0.1m, 창턱, 새시 금속 재질, 유리는 층별 투명도 차등 | [Kits] |
| 6 | 입면 입체: 발코니 난간 살, 옥상 물탱크·계단실, 차양, 실외기 | 큼 | 중간 | 통판 발코니를 난간 살로, 옥상 설비 추가. 작은 살은 CastShadow=false | [Kits] |
| 7 | 전 도로 보도·연석·가로수·전봇대·전선 | 큼 | 중간~높음 | 도로 등급별 단면(보도 폭·연석 높이) 적용, 소품은 템플릿 복제로 인스턴싱 | [Streetscape] |
| 8 | PBR Decal 디테일 | 중간~큼 | 낮음 | 맨홀, 배수구, 차선 마모, 벽 얼룩, 빗물 자국을 면 위 Decal(+Normal/Roughness)로. 파트 수 증가 없음 | [Streetscape][Kits] |
| 9 | 야간 발광(Emissive/Neon + Bloom) | 큼(야간) | 낮음 | 간판·쇼윈도·켜진 창에 Emissive 또는 Neon, Bloom Threshold 높게 | [Lighting][Kits] |
| 10 | 거리별 디테일 LOD + 스트리밍 정리, 장기적으로 SLIM 베이크 | 중간(성능으로 디테일 허용) | 중간 | 카메라에서 먼 건물은 창틀 생략 같은 단계별 생성. 안동 시내 확장 시 빌드 결과를 Edit에 베이크해 SLIM 검토 | [Data/streaming] |

추가 후보(순위 밖): 젖은 노면용 저roughness MaterialVariant(비 프리셋), 반복 소품 메시화(굽기), 시간대별 구름.

---

## 10. 확인하지 못한 것

- SLIM이 정식 출시됐는지(문서는 현재 기능처럼 설명, 공지 제목은 여전히 Client Beta).
- Decal PBR 맵(Normal/Roughness/Metalness)의 정확한 공개일.
- ColorCorrection LUT, Realistic Light Attenuation의 공개 시점(둘 다 Pending).
- 새 프리미티브(Cone/Capsule/Disc/둥근 모서리) 출시 여부 — PartType enum에는 아직 없음.
- 텍스처 업로드 최대 해상도(문서 내 4096/1024 문구 혼재).
- 평면 반사/SSR 존재 여부(문서에서 찾지 못함).
- 한국 실사 거리 제작 기법에 대한 구체적 공개 자료(사례 소개만 확인).
- RDC26 "최소 드로우 거리 500 studs", "NPC Dynamic Behavior" 출시 여부.
