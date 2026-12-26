# Engineering Record — Lane `nature` (`scene1/nature`)

Standards: `ENGINEERING.md` (Mode 1 — Contract, Threat Check, Sign-off per feature; Domains A, D, E).

---

## 1. PerimeterBarrier (`src/shared/Build/Kits/PerimeterBarrier.luau` + `src/shared/Nature/BarrierMath.luau`)

### Contract
- **Responsibility:** Enclose the 6-vertex L-shaped `DistrictBounds` polygon with an opaque, seamless perimeter barrier calculated to block all sightlines below the mathematical horizon from every reachable position, plus full-height closed collision.
- **Folder & Dependencies:** Shared build kit (`Build/Kits/PerimeterBarrier.luau`) depending one-way on `Data/DistrictBounds`, `Data/RoadNetwork`, `Data/Streets`, `Data/StreetsJeongha`, `Build/Geometry`, `Nature/BarrierMath`.
- **Failure Cases:**
  1. Corner gap at concave inner corner `V3 (-105, 115)` or 5 convex corners when edges shift outward by half wall thickness.
  2. Sightline from 15F apartment roof (`48.5 m`, eye `50.2 m`, max 3rd-person zoom camera `75.54 m`) peeking over the barrier into outside void/ground.
  3. High-speed character/camera tunneling through a panel joint or road-end gate seam.

### Threat Check
- **Exploits / Traversal Bypass:** High-speed sprint/jump or corner wedging against joints/gates. Prevented by `0.4 m` panel longitudinal overlap, `1.8 m` solid wall thickness, `3.4–4.0 m` overlapping full-height corner piers from `-2.0 m` to `160.0 m`, and continuous wall behind all 16 road-end gates.
- **Cost:** Static anchored geometry (~320 parts for 2,784 m perimeter), `CastShadow = false` above `4.2 m` to prevent costly long shadow frustums, `CanTouch = false` on all barrier parts, `CanQuery = false` on invisible sky-block and decorative pilasters.
- **Lifecycle:** Stateless build inside `Workspace.District`; destroyed cleanly on rebuild.

### Sign-off
- Pure math module (`Nature/BarrierMath.luau`) computes required height from max roof/camera inputs and verifies positive elevation angle `θ > 0°` across all corners/distances.
- Automated closed-collision check sweeps every segment, joint, corner, and road crossing at both walking and high-speed step probes.
- Zero runtime allocations, zero leaked connections, zero remnants of `BackdropHills` or `OuterFloor`.

---

## 2. ApartmentSite & Data/Sites (`src/shared/Data/Sites/Types.luau`, `Data/Sites/*.luau`, `Build/Kits/ApartmentSite.luau`)

### Contract
- **Responsibility:** Data-driven generation of apartment complex grounds (connected inner driveways, `2.5 × 5.0 m` painted parking bays with wheel stops, bay numbers, accessible/EV bays, parked cars via `Streetscape/Vehicles`, walkways, planting beds, 3-age trees, hedges, perimeter fences, gates/guard houses, playgrounds, waste shelters, bicycle stands).
- **Folder & Dependencies:** Shared data types (`Data/Sites/Types.luau`) → complex tables (`Data/Sites/*.luau`) → registry/validator (`Data/Sites/init.luau`) → builder (`Build/Kits/ApartmentSite.luau`) depending one-way on `Streetscape/Util`, `Streetscape/Vehicles`, `Nature/TreeBuilder`, `Nature/WallWeeds`, `Data/DistrictBounds`.
- **Failure Cases:**
  1. NaN/Inf or non-positive sizes in a complex data table (caught by `Sites.validate()` before any part is created).
  2. Parking bay or vehicle overlapping an existing apartment/shophouse footprint (prevented by rotated OBB check `insideAnyBuilding()`).
  3. Exceeding `Streetscape` part budget when scaling to all complexes (prevented by `Util.part` budget cap + 1-MeshPart instanced cars via `Vehicles.car`).

### Threat Check
- **Exploits:** Static world geometry; no client remotes.
- **Cost:** Uses instanced `MeshTemplates` cars (1 MeshPart per parked car), `Util.TAG_NEAR` / `Util.TAG_MID` LOD tags on fine props (bay numbers, wheel stops, fence pickets, recycle bins, bike loops), and `--!native` OBB math.
- **Lifecycle:** Built inside `Streetscape` model under `Workspace.District`; destroyed cleanly on rebuild.

### Sign-off
- `Sites.validate()` executes full 2D SAT rotated-OBB overlap checks on every whole `2.5 × 5.0 m` bay against every building footprint, every driveway/walkway segment, every planting bed, every other bay, and `DistrictBounds` corners.
- Regression proof: `Sites.validate` / `validate_sites.py` caught `43/106` colliding bays in commit `f2088a7` (`yawDeg = 186°` running west + aisle overlap); after introducing `facingSign` (`±1`) and aligning all aisles/rows to the `6.0°` parallel building grid, `SeokmiHanareum.luau` passes with `96/96` bays and `0` collisions.
- `site.verified = false` honestly reflects that 4 of 7 rows are layout-inferred (`verified = false`) while the 3 central courtyard rows (`LotA`, `LotB1`, `LotB2`) are marked `verified = true` from Kakao Road View 2026-03 shot 13 observations.
- Instanced vehicles and LOD tagging keep multi-complex part count fluent inside budget.

---

## 3. EdgeLand (`src/shared/Build/Kits/EdgeLand.luau`)

### Contract
- **Responsibility:** Fill every land strip between outer buildings/roads and the 6 `DistrictBounds` barrier edges with real cadastral land uses (parking lots, cultivated fields/orchards, landscaped retaining terraces, neighborhood parks, courtyards) so zero bare grey flat polygons meet the barrier.
- **Folder & Dependencies:** Shared build kit (`Build/Kits/EdgeLand.luau`) depending one-way on `Data/Sites/Types`, `Data/DistrictBounds`, `Streetscape/Util`, `Streetscape/Vehicles`, `Nature/TreeBuilder`, `Nature/WallWeeds`.
- **Failure Cases:**
  1. Edge parcel clipping outside `DistrictBounds` (clamped/checked with `DistrictBounds.contains`).
  2. Edge land overlapping existing buildings or public roadways (guarded by `Clearance` / building-road exclusion).
  3. Dark strip along barrier foot (resolved by extending turf/gravel/retaining-curb parcels cleanly to `0.2 m` of the inner barrier plinth).

### Threat Check
- **Exploits:** Static world geometry; no client remotes.
- **Cost:** Coarse ground surfaces + low-part retaining walls/fences + sparse 3-age trees and `TAG_NEAR` wall-foot weeds.
- **Lifecycle:** Built inside `Streetscape` model; cleanly destroyed on rebuild.

### Sign-off
- Covers all 6 barrier edges (`North`, `South`, `East`, `West`, `WestSouthStep`, `InnerStep`) with zero bare grey voids up to the wall.
- Respects `DistrictBounds` and `ctx.budget`.

---

## 4. FoliageWind & SeasonVFX (`src/shared/Nature/FoliageWind.luau`, `src/shared/Nature/SeasonVFX.luau`)

### Contract
- **Responsibility:** Drive `Workspace.GlobalWind` and subtle, dt-independent foliage/grass sway for visible nearby canopies (`WindCanopy`, `WindGrass`), plus early-spring `2026-03` ambience and particles.
- **Folder & Dependencies:** Shared client-run modules (`Nature/FoliageWind.luau`, `Nature/SeasonVFX.luau`) depending one-way on `Config`, `Nature/SeasonSpec`.
- **Failure Cases:**
  1. Streamed-out or destroyed canopy parts causing stale references or errors (handled by `GetInstanceRemovedSignal` + `AncestryChanged`/parent nil pruning).
  2. Off-screen or far trees consuming CPU per frame (prevented by camera distance + frustum dot-product culling before `BulkMoveTo`).
  3. Frame-rate dependent sway speed (prevented by computing phase purely from `os.clock()` inside `RunService.PreRender`, independent of `dt`).

### Threat Check
- **Exploits:** Client cosmetic only; reads `workspace:GetAttribute("WeatherOverride")` with strict type validation.
- **Cost:** Zero `GetDescendants()` at runtime; `CollectionService` event registration + pre-allocated scratch tables reused each tick + `workspace:BulkMoveTo` batching + camera frustum & `85 m` radius culling.
- **Lifecycle:** Explicit `FoliageWind.cleanup()` and `SeasonVFX.cleanup()` disconnect all `RBXScriptConnection`s and destroy created instances/sounds cleanly.

### Sign-off
- `PreRender` + `os.clock()` makes motion strictly dt-independent.
- Frustum + distance culling does zero work for out-of-sight trees; `GetInstanceRemovedSignal` cleans up streamed-out parts immediately.
- Single-MeshPart trees carry `WindPivotBottom = true` and pivot gently (`0.55°`) around their root base so trunks stay anchored to the ground.
- Explicit `cleanup()` methods guarantee zero leaked connections or instances.

---

## 5. Vegetation Placement & Part-Budget Guard (`WallWeeds.luau`, `SchoolLandscaping.luau`, `TreeBuilder.luau`)

### Contract
- **Responsibility:** Keep every grass/weed tuft strictly off carriageways and crosswalks, anchor school hedges inside raised granite planter beds within the `+6.5°` rotated `school-main` fence, and render all street/yard/complex trees as shared `MeshPart` instances (`v2` Blender templates when uploaded; existing `Tree_Pine`/`Tree_Ginkgo`/`Tree_Deciduous` 1-MeshPart templates before upload).
- **Failure Cases:**
  1. Unrotated school coordinates (`x=104.3, z=49.3`) shifted hedges onto the outer concrete sidewalk and weeds onto rotated roads/crosswalks (`v05`, `v07`, `v08`). Fixed by using `SCHOOL_CF = CFrame.Angles(0, math.rad(6.5), 0)` matching `Data/Blocks.luau` (`school-main`).
  2. Blind straight weed line along `x=121.5` crossed `강남6길` crosswalk and south commercial road. Fixed by removing the blind line and anchoring building-foot weeds via `Clearance.cast` ray hits (`<= 0.10 m` from real walls) + `WallWeeds.isSafeSpot()` rejecting any point inside `RoadIndex.inCarriageway(margin=0.90..1.05 m)` or within `2.5–5.0 m` of any `ctx.shared.crossings` / `road.crossS` crosswalk.
  3. Procedural 20–30 part tree fallback inflated `streetscape` by `+10,433` BaseParts (`MeshParts 586 -> 53`). Fixed by prioritizing `v2` Blender templates → existing shared `MeshPart` templates (`1 MeshPart` per tree, restoring `600+` shared MeshParts and cutting `>10k` BaseParts) → compact 4–6 part offline fallback.

### Current Lane State (Checkpoint)
- All 8 apartment/school complexes (`795` bays, `0` SAT collisions, `0` `CadastralLand_park` overlaps) committed and accepted (`verdict_nature_5..8`).
- `EdgeLand` + `EdgeParcels` (`44` parcels across all 6 barrier sides + continuous barrier-foot verge) committed (`b080de3`).
- `GraffitiMurals` + solid matte concrete `PerimeterBarrier` (`owner_barrier_graffiti`): `46` static `SurfaceGui`s (`27` lower `1024×256` `MaxDistance=900` studs + `19` upper `1024×512` `MaxDistance=2200` studs), `LightInfluence=1`, `Brightness=1`, `0` per-frame work, `14` original Andong/Jeongha-dong themes (`0` neighbor/edge repeats), `4,528`-probe `0`-breach closed collision, plus `14` scripted `1024×512` PNGs in `assets/blender/nature/graffiti/png/` logged with SHA-256 in `docs/scene1/uploads_nature.md`.

---

## 6. Graffiti Concrete Perimeter Barrier (`src/shared/Nature/GraffitiMurals.luau`, `src/shared/Build/Kits/PerimeterBarrier.luau`)

### Contract
- **Responsibility:** Replace the sky-melting `Neon`/`BarrierHorizonSync` wall with a real, solid, matte painted precast concrete wall along all 6 sides (`0..10m` dense eye-level street art; `10..82m` monumental Andong/Jeongha-dong murals; `82..160m` invisible closed collision), keeping `BarrierMath` height and `0`-breach collision untouched.
- **Dependencies:** `Nature/GraffitiMurals` (pure static UI builder using `Path2D`, `UIGradient`, `UIStroke`, `NotoSansCJKFallback`) ← `Build/Kits/PerimeterBarrier`; `BarrierHorizonSync` neutralized to a clean no-op and removed from `SeasonVFX`.
- **Failure Cases:**
  1. `SignSurface.fixModelSigns` or `NightLights` overriding `LightInfluence` to `0` / `MaxDistance` to `220` studs and making murals glow at night. Mitigated by parenting each `GraffitiMural` under a `Folder("MuralHost")` child with `Adornee = panel` and `GraffitiMural = true` attribute, plus defense-in-depth skip request for `integ`.
  2. Visual repeat along one street view. Prevented by deterministic de-duplication across 14 themes (`0` upper, `0` lower, `0` vertical, `0` intra-edge repeats).

### Threat Check
- **Cost:** Only `46` total `SurfaceGui`s across `2,784 m` of perimeter wall, `0` per-frame scripts, `CastShadow = false` above `4.2 m`.
- **Lighting:** `LightInfluence = 1`, `Brightness = 1`, `AlwaysOnTop = false` — matte paint readable by day and illuminated naturally by street lamps at night (zero glow).
- **Content Safety:** 100% original Andong/Jeongha-dong motifs (Hahoe mask, Nakdong river, Woryeonggyo bridge, cranes, red pine, Hangul `안동`/`정하동`/`강남`, spring butterflies, Dosan rooflines, festival ribbons, koi & lotus, school collage); zero logos, real tags, or inappropriate imagery.

### Sign-off
- `stylua --check`, `selene` (0 errors, 0 warnings), `rojo build`, and `4,528`-probe `BarrierMath` closed-collision audit all PASS (`0` breaches).
