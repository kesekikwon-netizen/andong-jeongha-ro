# Scene 1 Pre-Rebuild Studio Baseline Audit

- **Date:** 2026-12-26 (KST)
- **Target Studio:** `placeId 103715566036741` (Edit mode, single open Studio window)
- **Git Base Commit:** `5433629` (`integ/scene1`)
- **Machine-Readable Manifest:** `docs/scene1/studio_only_manifest.json`
- **Recovery Script:** `scripts/restore_mesh_templates.luau`

## 1. Verdict: Safe to Rebuild `Workspace.District`

Nothing in `Workspace.District` is lost by running `Builder.build()`:

1. **Scripts (167 / 167 byte-for-byte identical):**
   - `ReplicatedStorage.Shared`: 148 scripts
   - `ServerScriptService.Server`: 10 scripts
   - `StarterPlayer.StarterPlayerScripts.Client`: 9 scripts
   - Studio-only scripts: `0` · Disk-only scripts: `0` · Source diffs: `0` (verified by Adler-32 checksum + byte length over all 167 `LuaSourceContainer`s).
   - No scripts exist in `Workspace`, `ServerStorage`, or `StarterGui`.
2. **`Workspace.District` (0 hand edits):**
   - `421` top-level children = `397` models carrying `blockId` + `4` `Ground` parts + `1` `GateSpawn` + `6` system models (`CadastralGround`, `RoadNetwork`, `Playgrounds`, `BackdropHills`, `Streetscape`, `PerimeterBarrier`) + `9` street models (`SchoolEast`, `SchoolNorth`, `SchoolSouth`, `SchoolWest`, `Gangnam6Gil`, `Gangnam6GilEast`, `Gangnam7Gil`, `SouthLane`, `ConnectorWest`) + `4` `StreetFurniture_*` models.
   - `unexpectedDistrict = []` (zero manual additions or hand-edited top-level instances).
   - `District` totals: **137,126 BaseParts** (`587` MeshParts), **163,107 descendants**.
   - Hard gates at baseline: `walkCrossingRoad=0`, `poleInRoad=0`, `seamGaps=0`, `lineThroughJunction=0`, `propsOnRoad=0`.
   - Info metric: `sidewalkOnRoad=304` (first: `SidewalkPaving@(390,112)m in Road_001_강남9길 over RoadNetwork`).
3. **`MaterialService` (10 / 10 rebuilt from code):**
   - `MaterialService.RoMaterials` contains exactly the 10 `MaterialVariant`s defined in `src/shared/Build/Materials/MaterialLibrary.luau` (`RoAsphaltWorn`, `RoPaintedRender`, `RoStoneTile`, `RoMetalRoof`, `RoPavingBlock`, `RoRedBrick`, `RoDarkStone`, `RoClayRoofTile`, `RoConcreteSmooth`, `RoCeramicWallTile`), with identical Asset IDs, `StudsPerTile`, and `MetalnessMap` (only `RoMetalRoof` uses metalness).

## 2. Studio-Only Content (NOT in `src/` or `default.project.json`)

The following instances exist only inside the Studio place file and are **never destroyed by `Builder.build()`** (which resets only `Workspace.District`), nor by Rojo (`default.project.json` sets `$ignoreUnknownInstances: true` on `ReplicatedStorage`, `ServerScriptService`, and `StarterPlayerScripts`). Their metadata has been captured in files so they can be restored if needed.

### 2.1 `ReplicatedStorage.MeshTemplates` (6 Models, 18 Descendants)

Used by `src/shared/Build/MeshTemplates.luau` (cloned into `Streetscape` trees and parked vehicles; 587 MeshParts in `District`). Not present in `src/`; backed up as asset IDs in `docs/scene1/studio_only_manifest.json` and restorable via `scripts/restore_mesh_templates.luau`.

| Template | PublishedAssetId | MeshId | TextureID | BB Size (studs) | ForwardYawDeg |
|---|---|---|---|---|---|
| `Tree_Deciduous` | `109322007512747` | `rbxassetid://135085993809192` | `rbxassetid://93919379766470` | `15.86 × 18.96 × 16.00` | `0` |
| `Tree_Ginkgo` | `73019363453865` | `rbxassetid://88080907108574` | `rbxassetid://87474885149798` | `13.00 × 15.11 × 12.55` | `0` |
| `Tree_Pine` | `124167655744965` | `rbxassetid://132007849459394` | `rbxassetid://81295411837216` | `14.14 × 19.99 × 14.84` | `0` |
| `Car_Sedan` | `76914800095563` | `rbxassetid://113313980071157` | `rbxassetid://126697158130868` | `6.50 × 4.43 × 11.27` | `0` |
| `Car_SUV` | `87058947700673` | `rbxassetid://102905382589727` | `rbxassetid://130123454651907` | `6.70 × 5.07 × 10.29` | `0` |
| `Car_Porter` | `114963337819421` | `rbxassetid://103501571713171` | `rbxassetid://106788508881752` | `6.20 × 6.76 × 10.04` | `0` |

All six models share structure `Model -> body (Model) -> body_geom (MeshPart)` with `Material=Plastic`, `Color=(163,162,165)`, `RenderFidelity=Automatic`, `CollisionFidelity=Default`, `DoubleSided=false`, no `SurfaceAppearance`.

### 2.2 `Lighting` Children

- Recreated/managed by `src/shared/Lighting/Presets.luau`:
  - `AndongAtmosphere` (`Atmosphere`: Density `0.34`, Haze `1.65`, Glare `0.14`, StartDistance `180`)
  - `RoBloom` (`BloomEffect`: Intensity `0.24`, Size `22`, Threshold `1.5`)
  - `RoSunRays` (`SunRaysEffect`: Intensity `0.06`, Spread `0.55`)
  - `RoColorCorrection` (`ColorCorrectionEffect`: Brightness `0.01`, Contrast `0.08`, Saturation `0.04`)
  - `RoDepthOfField` (`DepthOfFieldEffect`: Enabled `false`, FocusDistance `120`, InFocusRadius `380`, FarIntensity `0`)
- **Studio-only child (NOT created by `Presets.luau`):**
  - `ColorGrading` (`ColorGradingEffect`): `Enabled = true`, `TonemapperPreset = Enum.TonemapperPreset.Retro`.
  - **Note for `scene1/life`:** `ColorGrading` is currently active in Studio with `Retro` tonemapper, which is not yet codified in `Presets.luau`. `Builder.build()` does not delete `Lighting` children, so it persists until `scene1/life` explicitly manages `ColorGradingEffect` (per `docs/roblox_tech_2026.md` §1, `Default` tonemapper is recommended over `Retro` for realistic daylight).
- `Sky`: None (Studio default skybox).
- `Lighting` properties: `LightingStyle = Realistic`, `PrioritizeLightingQuality = true`, `GlobalShadows = true`, `ClockTime = 14.5`, `Brightness = 3`, `ShadowSoftness = 0.15`, `ExposureCompensation = 0.15`, `EnvironmentDiffuseScale = 0.45`, `EnvironmentSpecularScale = 0.50`, `GeographicLatitude = 36.55`.

### 2.3 `ServerStorage` Survey Backups (DO NOT DELETE)

Four historical survey backup folders exist only in Studio's `ServerStorage`:
- `ApartmentSurveyBackup_20261225` (4,761 descendants)
- `ApartmentSurveyBackup_Hyunjin12_20261225` (2,456 descendants)
- `Gangnam1NorthJunctionBackup_Round8` (5 descendants)
- `Gangnam2InternalRound9_JunctionBackup` (26 descendants)
- `__Rojo_SessionLock` (`ObjectValue`)

`Builder.build()` and `scripts/studio_sync.py` never touch `ServerStorage`.

### 2.4 `Workspace` Streaming State & Pre-Existing CI Status

- `Workspace.StreamingEnabled = false` (`StreamingMinRadius = 64`, `StreamingTargetRadius = 1024`, `StreamingIntegrityMode = Default`, `StreamOutBehavior = Default`).
- `Workspace.Terrain`: empty (`0` descendants; no `Clouds` child yet).
- **Pre-existing `ci/verify.py` baseline at `5433629`:**
  - `rojo-build`: **PASS**
  - `python-selftest`: **PASS**
  - `selene src`: **1 pre-existing error** (`src/shared/Build/Streetscape/Vehicles.luau:121` `if_same_then_else` — `life` lane) + **6 warnings** (`RoadNet.luau`, `Street.luau`, `KoreanStreet.luau`, `Shophouse.luau`).
  - `stylua --check src`: **pre-existing formatting diffs** in generated `src/shared/Data/Andong/*` data files and several `Streetscape`/`Roads` files.
- **Sync gap identified:** `scripts/studio_sync.py` currently pushes only `src/shared` → `ReplicatedStorage.Shared`. It must be extended to also push `src/server` → `ServerScriptService.Server` and `src/client` → `StarterPlayer.StarterPlayerScripts.Client` so `init` scripts and `life` lane client modules (`src/client/{Audio,People}/*`) stay in sync.
