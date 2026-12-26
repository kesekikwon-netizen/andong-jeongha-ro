# Engineering Sign-Off — Lane `facade` (`S1-facade-1` / `verdict_facade_1` & `verdict_facade_2`)

Applied standards: `ENGINEERING.md` (Domains A, D, E), `ORDER.yaml`, `docs/STANDING_ORDERS.md`.

---

## Current State & Roadmap (`verdict_facade_1` + `verdict_facade_2`)

- **Accepted baseline (`aa05f6a..8337ae7`, merged in `integ/scene1` `6707af3`):** School red brick & white bands, PBR material calibration, 41 Scene 1 profiles, 34 apartment complex profiles.
- **Blocking Round 2 gate (`verdict_facade_2` — `fix_before_new_blocks`):**
  1. **Part-count cut (below pre-merge `147,002`):** Reduced `WindowKit` from 14–17 parts/window to 3–4 near / 2 mid / 1 band (and 1 MeshPart once `FacadeWinDouble` / `FacadeWinSliding3` / `FacadeWinSchoolRibbon` are uploaded), merged continuous 1F shopfronts, merged school classroom ribbon bands + full-height brick piers, merged apartment north-face framed ribbons, stripped redundant micro-parts on non-hero/back walls.
  2. **Daylight sky-reflective glass (no flat dark navy):** Upgraded `WindowKit`, `Shophouse`, `School`, `Apartment`, `BalconyKit`, `KitFacade`, `MaterialSpecs`, and `ApartmentComplexes` to sky-tinted daylight glass (`RGB(172..194, 196..212, 216..224)`, `Reflectance = 0.48–0.58`, `Transparency = 0.30–0.36` upper; `Transparency = 0.68`, `Reflectance = 0.28` clear 1F shopfronts over warm daylight interiors) with 5 deterministic daylight curtain/blind backings.
  3. **Geometry, material & sign/door/roof fixes:**
     - `MaterialSpecs.luau` + `ExteriorPbr.luau`: Fixed `NAME_RULES` false positives (`StorefrontKickplate`, `StorefrontTransom`, `StorefrontCollider`, `WindowSill`, `WindowPrivacyFilm`, `GuardBoxWindowFrame`, `RoadCone*`), skipped invisible colliders (`Transparency >= 0.99`), added missing `ROLE_VARIANT` mappings (`BalconySlab`, `BalconySpandrel`, `BalconyPartition`, `RooftopRoomWall`, `FloorBandStone`, `Cornice`, `WindowSill`, `PartyWall`, `StorefrontKickplate`, `ShopPortalJamb/Head`).
     - `MaterialLibrary.luau`: Replaced lumpy `RBX_LIMESTONE` normal map on `RoGranitePanel` with flat machined `RBX_GRANITE` (keeping `BaseMaterial = Enum.Material.Limestone` so every part's `BaseMaterial == MaterialVariant.BaseMaterial` holds).
     - `School.luau`: Red-brown brick gate piers (`RGB(152, 82, 62)`, `Brick`, `Cladding="brick_red"`) + light-grey stone caps (`RGB(196, 194, 188)`), tightened `SolarDisplayBox` & `SolarPanel` truss attachment, fixed `NorthWing_EastEndWing` coplanar Z-fighting and `SouthAnnex` hidden roof overlap, ribbon classroom windows (~240 parts vs ~4,480).
     - `Shophouse.luau` + `KitFacade.luau`: Clean 1F vertical stacking (`fasciaBot >= 2.62m` above `ShopfrontDepth` `PortalHead`), moved 2F `SubShopSign` to 2F slab spandrel (`floorHeight + 0.44m`, below `sill >= 0.86m`), hollow 3-piece non-interior door frames, split `DeckRail` around doorway (`강남1길 77`), skipped open piloti-side storefront (`강남1길 75`/`101`), moved rooftop `ACUnit` inside flat-roof branch only, flush inset parapets with zero corner Z-fighting, `sidesFor` caps street-facing open side clearance at `0.85m` to stop side-corner AC protrusion, darkened `강남1길 81` charcoal slate (`RGB(66, 70, 76)`).
     - `Apartment.luau` + `BalconyKit.luau` + `FacadeDetail.luau` + `FacadeRelief.luau`: Zero Z-fighting depth layers in `BalconyKit.stack`, flush end partitions, above-ground `BalconySlab_F1`, flush south `PodiumBase`/`PodiumCornice`/`ComplexAccentBand`, flat stepped roofs for `seokmi`/`hyunjin1` matching 2026-03 road-view shots, framed north-face window ribbons, skipped `FacadeDetail` sills/mullions and `FacadeRelief` coping/plinth on apartments (fixing floating Coping outlines on height-overridden buildings).
     - `RoofKit.luau`: Auto-aligned `hip` ridge axis to long side (`L >= S`) so hip roofs never overhang narrow side walls.
  4. **Ordinary-town 4-block architecture (`verdict_facade_1`, committed `c9660ff..e108304`):**
     - `src/shared/Data/Facades/init.luau` aggregates `Scene1Facades` + `BlockGangnam1`, `BlockGangnam2_14`, `BlockInnerSouth`, `BlockOuterBarrier` (375/375 in-barrier buildings).
     - `Scene1FacadesValidator.luau` validates all loaded blocks, barrier coverage (`VWorldBlocks` inside `DistrictBounds`), verified vs unverified counts, and 28m spatial neighbor diversity.
     - Single-MeshPart template lookup hooks wired across `WindowKit` (`FacadeWinDouble`, `FacadeWinSliding3`, `FacadeWinSchoolRibbon`), `RooftopEquipment` (`FacadeAcOutdoorUnit`, `FacadeRooftopWaterTank`), `Shophouse` (`FacadeGasMeterBox`), and `Apartment` (`FacadeAptEntranceCanopy`) with automatic lean procedural fallback.
- **Owner Priority 1 (`owner_apartment_names`):**
  - Removed all opaque `1.4m` apartment brand/dong/motto boards on every wall of all 28 residential dongs and institutional towers.
  - Added direct wall-painted lettering (`paintWallText`: `Transparency = 1` flush carrier `0.02m` off wall, `SurfaceGui` `BackgroundTransparency = 1`, `LightInfluence = 0.35`, `MaxDistance = 2500` / `BrandSign_` & `FacadeDong_` prefixes so `SignSurface` preserves 750-stud / 210m visibility) driven by `data/observations/apartment_names.json` → `ApartmentComplexes.luau`.
  - Brand letters `2.5–2.9m`, dong numbers `3.5–3.8m`, verified mottos ONLY on `seokmi` `101`/`102`/`103` (zero unverified mottos); world-to-local wall transform handles rotated slabs (e.g. `106동` at `-85.5°`); 2.15–2.35m solid rooftop parapet backs all `north`/`south` upper-wall names cleanly with zero sky-floating or window/core overlap.
  - Added 5 honed granite main-entrance stone monuments (`buildEntranceMonument`, pre-inverse-rotated against `Builder.applyRotation` to land on clear `+X` roadside flanks with zero driveway/gate overlap, 5–7 parts each).

---

## Feature 1: Shared Types, Registry & Static Validation (`Data/FacadeTypes.luau`, `Data/Facades/init.luau`, `Data/Scene1Facades.luau`, `Data/ApartmentComplexes.luau`, `Data/Scene1FacadesValidator.luau`)

### 1. Contract
- **Responsibility & folder:** `src/shared/Data/` and `data/observations/`. Pure immutable schema types (`FacadeTypes.luau`), unified registry (`Facades/init.luau`), per-building profiles (`Scene1Facades.luau`, `Facades/Block*.luau`, `ApartmentComplexes.luau`), and pure static validator (`Scene1FacadesValidator.luau`).
- **Dependencies:** `FacadeTypes` (leaf) ← `Scene1Facades`, `Facades/Block*`, `ApartmentComplexes`, `MaterialSpecs` ← `Facades/init` ← `Scene1FacadesValidator`, `Kits/*`, `Details/KitFacade`. Strict one-way DAG, zero circular requires.
- **Failure cases:**
  1. Missing block module during phased rollout → `Facades/init.luau` uses `script:FindFirstChild(modName)` + `pcall(require, child)` so absent blocks are skipped cleanly without runtime error.
  2. Unknown `cladding` or out-of-range dimensions/weathering/RGB/pitch/recess → flagged by `Scene1FacadesValidator.validateScene1()`.
  3. Duplicate unverified neighbor within 28m → flagged by `Scene1FacadesValidator.validateBarrierCoverage()` / `validateAll()`.

### 2. Threat Check
- Static read-only tables and pure validation functions; no remotes, no DataStore, no player input, no persistent state.

### 3. Sign-Off
- Zero circular dependencies; `--!strict` (and `--!native` on validator); verified clean under `stylua`, `selene` (0 errors/warnings), and `rojo build`.

---

## Feature 2: Korean Facade PBR Material Set (`Build/Materials/MaterialLibrary.luau`, `Data/MaterialSpecs.luau`, `Build/Materials/ExteriorPbr.luau`)

### 1. Contract
- **Responsibility & folder:** `src/shared/Build/Materials/` + `src/shared/Data/MaterialSpecs.luau`. Ensures real-scale Korean facade `MaterialVariant` instances under `MaterialService.RoMaterials` using Roblox official 2022+ neutral-albedo PBR asset IDs (`create.roblox.com/docs/parts/materials.md`) with exact `BasePart.Material == MaterialVariant.BaseMaterial` parity.
- **Dependencies:** `MaterialLibrary` (leaf); `MaterialSpecs` (leaf); `ExteriorPbr` → `MaterialSpecs`, `CollectionService`, `MaterialService`.
- **Failure cases:**
  1. Substring false positives on non-glass / non-road parts (`WindowSill`, `StorefrontKickplate`, `StorefrontCollider`, `RoadCone*`) → blocked by `NAME_EXCLUSIONS` in `MaterialSpecs.luau` and `part.Transparency >= 0.99` guard in `ExteriorPbr.luau`.
  2. `MaterialPattern` unavailable on older engine builds → guarded with `pcall`.
  3. Parts with `SurfaceGui`, `SurfaceAppearance`, `Cladding`, or `FacadeExact` → `ExteriorPbr.apply()` preserves exact colours/transparencies.

### 2. Threat Check
- Build-time material configuration only; idempotent across rebuilds (`variantCache` reset per call; zero connections).

### 3. Sign-Off
- Flat machined granite panels (`RoGranitePanel` on `RBX_GRANITE` maps under `Limestone`), calibrated `StudsPerTile`, complete `ROLE_VARIANT` coverage, daylight glass spec.

---

## Feature 3: Modular Facade Kits & Apartment Complex Overhaul (`Kits/{WindowKit,RoofKit,FacadeTrim,BalconyKit,RooftopEquipment,Shophouse,School,Apartment}.luau`, `Details/{KitFacade,FacadeDetail}.luau`, `DetailProps/FacadeRelief.luau`)

### 1. Contract
- **Responsibility & folder:** `src/shared/Build/Kits/`, `Details/`, `DetailProps/`. Deterministic build-time geometry generators (`--!strict --!native`) translating `FacadeProfile` / `ApartmentComplexProfile` into anchored architectural parts through `Geometry.box` and `KitCommon`, with optional single-MeshPart template lookup (`ReplicatedStorage` / `ServerStorage` `MeshTemplates` / `FacadeTemplates`).
- **Dependencies:** `KitCommon` → `Geometry`, `Config`; leaf kits (`WindowKit`, `RoofKit`, `BalconyKit`, `FacadeTrim`, `RooftopEquipment`) → `KitCommon`; high-level kits (`Shophouse`, `School`, `Apartment`) → `Geometry`, `KitCommon`, `RoofKit`/`WindowKit`, `Data/*`; `KitFacade` → `Kits/*`, `Data/*`.
- **Failure cases:**
  1. Missing uploaded MeshPart templates → seamless automatic fallback to lean 2–4 part procedural builders with identical world-space alignment (`bottom-center` pivot, `+Z` front).
  2. Narrow footprints (`width < 4m`, `depth < 4m`) or `depth > width` on hip roofs → `math.clamp`/`math.max` guards and automatic hip `ridgeAxis` long-axis alignment prevent negative sizes or overhanging roof wedges.
  3. Budget exhaustion in `KitCommon.Budget` → `WindowKit.grid` degrades uniformly (`near` → `mid` → `far`, auto-`mid` on 4F+) and `Shared.room` drops atomic groups cleanly.
  4. Non-apartment buildings tagged `kind = "apartment"` (`성희여자고등학교`, `남광빌딩`, `힐스타`) → `Apartment.luau` sets `buildingType` so `KitFacade.buildApartment`, `FacadeDetail`, and `FacadeRelief` never attach apartment balconies or conflicting coping.

### 2. Threat Check
- **Cost & allocation:** Build-time only (zero per-frame Heartbeat/RenderStepped work); `--!native` on all geometry kits; `WindowKit` clones cached templates via `KitCommon.template` + `PivotTo`; continuous horizontal ribbons on 1F shopfronts, school classrooms, apartment north faces, and back walls cut ~55,000–65,000 parts off the 375-building district; spatial hash (`CELL = 30m`) in `KitFacade.setNeighbors` avoids O(N²) scans.
- **Cleanup / lifecycle:** All generated parts live inside each building `Model` under `workspace.District`; `Builder.resetFolder()` destroys the whole tree cleanly, and `KitCommon.clearTemplates()` disposes cached templates. Zero leaked connections or threads.
- **Edge cases:** Nil `params`, missing profile entries, partial piloti + `interiorKind`, `floorHeight = 3.4m` sign/portal clearance, and `SubShopSign` 2F spandrel clearance are all guarded explicitly.

### 3. Sign-Off
- Every facade generator uses `--!strict --!native`, deterministic seeds, bounded budgets, zero Z-fighting layer offsets, daylight sky-reflective glass, and MeshPart template hooks; verified clean with `stylua`, `selene`, `rojo build`, and `ci/verify.py`.
