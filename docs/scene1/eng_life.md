# Engineering Contract, Threat Check & Sign-off — Lane `life` (`S1-life-1`)

Target map: Jeongha-dong, Andong (whole perimeter barrier interior `x -256..532, z -258..346`, Scene 1 hero corridor `x 60..175, z -110..110`, Gangnam 1-gil in front of Andong Gangnam Elementary School).
Branch: `scene1/life`. Standards: `ENGINEERING.md` (Domains D, C, B, A), `docs/STANDING_ORDERS.md`, `docs/roblox_tech_2026.md`.

---

## 1. Lighting, Atmosphere, DayCycle, NightLights & Quality Switch

### Contract
- **Server authority (`src/shared/DayCycle.luau`)**: Owns `Lighting.ClockTime` via `workspace:GetServerTimeNow()` (with `ClockOverride` and `TimePreset` workspace attribute hooks for QA captures). Replicates clock cleanly to all clients; clients never fight server `ClockTime`.
- **Presets (`src/shared/Lighting/Presets.luau`)**: Pure deterministic time-of-day interpolation (`dawn` 05:45, `morning` 08:30, `afternoon` 15:00 at latitude `36.55°`, `dusk` 18:15, `night` 22:00). Uses `LightingStyle.Realistic`, `PrioritizeLightingQuality = true`, `ColorGradingEffect`, `Atmosphere` (`StartDistance`, `Density`, `Offset`, `Haze`, `Glare`, `Color`, `Decay`), `BloomEffect`, `ColorCorrectionEffect`, `SunRaysEffect`, `DepthOfFieldEffect`, and `Terrain.Clouds`.
  - Pass 2 (`15a0809`): Removed teal sky cast (neutral `ColorCorrection.TintColor`) and lifted crushed asphalt/shade.
  - **Day Pass 3 (`6f9a2c3`, restored per `verdict_life_9` after `integ 4fae1de` grey asphalt `RGB(58,60,65)`)**:
    - `afternoon`: `ExposureCompensation = 0.18`, `Brightness = 3.6`, `Ambient = RGB(114, 116, 120)`, `OutdoorAmbient = RGB(158, 162, 170)`, `ColorShift_Top = RGB(255, 238, 210)`, `ColorShift_Bottom = RGB(146, 152, 162)`, `Density = 0.15`, `Haze = 1.45`, `StartDistance = 340`, `Atmosphere.Color = RGB(232, 238, 246)`, `Atmosphere.Decay = RGB(116, 154, 214)` (`setupBase()` default `ExposureCompensation = 0.18`). Verified on `road_check_2150b` (`v02/v03/v08` sunlit road `lin 0.126–0.157`, `v08` shade `0.077`, 0% road clip).
    - `morning`: `ExposureCompensation = 0.15`, `Brightness = 3.35`, `Ambient = RGB(108, 112, 118)`, `OutdoorAmbient = RGB(152, 158, 168)`.
  - **Night Pass 4 (calibrated on `road_check_2150b` `4fae1de` grey roads)**:
    - Preserves deep dark-blue night sky (`Clouds` Cover=0.74, Density=0.38, Color `RGB(40, 62, 114)`; `Atmosphere` Color `RGB(24, 38, 74)`, Decay `RGB(14, 22, 48)`) and keeps `v08` dark-gap readability (`lin 0.04–0.07`) while eliminating `v02/v03` 2× road overlit, 79% white-wall clip, and cool road cast (`Brightness = 0.65`, `ExposureCompensation = 0.10`, `Ambient = RGB(48, 56, 76)`, `OutdoorAmbient = RGB(64, 78, 108)`, `ColorShift_Top = RGB(118, 142, 196)`, `ColorShift_Bottom = RGB(52, 62, 86)`, `EnvDiffuse = 0.56`, `EnvSpecular = 0.44`, `CC Brightness = 0.018`, `Contrast = 0.0`, `TintColor = RGB(228, 234, 248)`, `Bloom Intensity = 0.18 / Threshold = 1.45`).
    - `syncBarrierHorizon`: Syncs both `"BarrierHorizon"` tagged parts AND any `Neon` `BasePart` inside `PerimeterBarrier` models to `RGB(14, 24, 48)` at night so the west barrier never glows cyan.
  - Wet-road & heat-haze effects: `Presets.setWetness(0..1)` / `workspace:GetAttribute("RoadWetness")` raises `EnvironmentSpecularScale` (gated by `Quality.wetRoadSheen`); afternoon heat-haze boost gated by `Quality.dof`.
- **NightLights (`src/shared/NightLights.luau`)**:
  - Upgrades every streetlamp & pole security lamp (`NightLight` / `NightLens` tags) to balanced Korean 3000K–3800K LED pools (`SpotLight Angle=152, Range=54, Brightness=1.65..1.95, Shadows=false`) paired with a `-8.5 stud` (`2.4 m`) downward `Attachment` `PointLight` (`RoLampRoadPool`, `Range=46, Brightness=0.68..0.78, Shadows=false`) plus 5 targeted `RoNightStreetPools` gap-fill pools (`Range=46, Brightness=0.62..0.72`, cleaning up any excess legacy anchors) so warm overlapping pools illuminate grey asphalt cleanly without clipping nearby white facades.
  - Illuminates real ground-floor storefront windows (`y 0.45..3.55 m`, `Glass` or thin `SmoothPlastic` storefront/window panes, 4.5 m spatial dedup) with warm amber `SHOP_GLASS_GLOW` (`RGB(156,118,74)`..`RGB(140,130,112)`, 0% clip) and controlled outward pavement-spill `PointLight`s (`RoNightShopSpill`, `Range=30`, `Brightness=0.68`, `Shadows=false`) plus optional `RoShopBreath` warm night mist (`ParticleEmitter`, `high = 6`, `medium = 2`, `low = 0`).
  - **Vehicle/Pedestrian exclusion guard (`considerShopGlass` & `considerWindow`)**: Explicitly rejects any `BasePart` with `Role` `CarGlass` / `ParkedCarMesh` / `Car*` / `Scooter*` or any ancestor named `CurbParkedVehicles` / `TrafficLocal` / `PeopleLocal` or with `Role` `ParkedCar` / `ParkedScooter` / `Pedestrian` or name prefix `CurbCar_` / `ParkedCar_` / `Car_`, preventing parked car cabins from ever glowing neon or emitting shop spills.
  - **Play = Preview parity & zero popping (`49ff714`, `verdict_life_6`)**: Unified caps (`high: 68 lamps / 42 shop spills / 95 m`, `medium: 40 / 24 / 70 m`, `low: 20 / 10 / 48 m`), nearest-first sorting around camera/player, smooth 18 m spatial fade band + exponential temporal lerp (`FADE_RATE = 4.5/s`). Zero lights left on during day (`NightLights.preview(false)` disables 100% of streetlamp & fill lights).
- **Quality Switch (`src/shared/Lighting/Quality.luau`)**: Priority `workspace:GetAttribute("LifeQuality")` > `Quality.set()` > auto (`UserInputService.PreferredInput` + rolling 6 s downgrade >38 ms / 14 s upgrade <18 ms). Explicit `Quality.stopMonitor()` and `NightLights.stop()` disconnect all connections and destroy all runtime attachments/lights/emitters.

### Threat Check
- *Failure mode*: Client `NightLights` leaks lights or connections on respawn/stop, or enables 700+ district lamps simultaneously causing GPU fill-rate collapse.
  - *Mitigation*: Hard per-tier active light caps (`68/40/20` lamps, `42/24/10` shop spills), `Shadows = false` on all local street/shop fill lights, reusable scratch arrays (`lampSortScratch`, `spillSortScratch`, zero per-frame allocations in `stepLightFades`), and full teardown in `NightLights.stop()`.
- *Failure mode*: Unbounded `RoadWetness` or `LifeQuality` attribute values (NaN / invalid string).
  - *Mitigation*: Strict whitelist (`"high" | "medium" | "low"`) in `Quality.normalizeTier` and `math.clamp(v, 0, 1)` in `Presets.effectiveWetness`.

### Sign-off
- `--!strict` clean, `stylua --check` PASS, `selene` 0 errors / 0 warnings, `qa/test_life_systems.py` PASS. Day Pass 3 restored and Night Pass 4 calibrated directly against `road_check_2150b` (`4fae1de` grey asphalt) pixel measurements.

---

## 2. Spatial Neighbourhood Audio (`src/shared/Audio/*`, `src/client/Audio/*`)

### Contract
- **100% Modern Roblox Audio API**: `AudioPlayer` (`.Asset` string), `AudioEmitter` (`DistanceAttenuationMode.InverseTapered`), `AudioListener` (via `SoundService.DefaultListenerLocation = Enum.ListenerLocation.Camera` with `Camera` fallback), `AudioDeviceOutput`, `AudioFader` (master + per-bus volume), `AudioEqualizer` (per-surface footstep & street EQ), `AudioReverb` (alley/courtyard ambience), connected via `Wire` instances. Zero legacy `Sound`, `SoundGroup`, or `PlayLocalSound` APIs.
- **Provenance (`verdict_life_1`, commit `2e307a4`)**: 100% verified `ProSoundEffects` Creator Store Free assets + `Roblox` built-in footsteps fallback. All 9 previously flagged user-uploaded sound IDs (`Diman_x86`, `Dima63945`, `YuvoNet`, `StarWithABlox`) were permanently removed and logged in `docs/scene1/audio_sources_life.md`.
- **Soundscape (`src/client/Audio/Soundscape.luau`)**: Distance-culled emitters capped by `Quality.limits().maxAudioEmitters` (`24 / 14 / 8`), power-line hum gated by `ambientWires`, school bell & playground chatter triggered strictly on `DayCycle.schoolPhase` hours, shop entrance chimes triggered on storefront proximity.
- **Footsteps (`src/client/Audio/Footsteps.luau`)**: Surface material raycast (`Asphalt`, `Concrete`, `Grass`, `Metal`, `Wood`, `Gravel`) -> per-surface `AudioEqualizer` shaping and playback gating; explicit `CharacterRemoving` + `Footsteps.stop()` cleanup disconnecting all listeners and destroying every `Wire` and `Audio*` node.

### Threat Check
- *Failure mode*: Character respawn leaks `AudioPlayer`/`Wire`/`RBXScriptConnection` instances or plays orphaned footsteps.
  - *Mitigation*: `Footsteps.luau` cleans up on `CharacterRemoving` before rebinding on `CharacterAdded`, and `Audio.stop()` tears down the entire `SoundGraph` bus tree cleanly.
- *Failure mode*: Unlicensed or deleted third-party audio asset silently failing or violating rights rules.
  - *Mitigation*: Automated check in `qa/test_life_systems.py` asserts zero banned user-upload IDs in `Catalog.luau` and `audio_sources_life.md`; live Studio `IsReady` / `TimeLength > 0` check recorded in `audio_sources_life.md` / `not_verified` (read-only Studio rule prevents lane `life` from spawning test `AudioPlayer`s directly; verified via `integ` playtest request).

### Sign-off
- `--!strict` clean, `stylua --check` PASS, `selene` 0 errors / 0 warnings. Audio provenance audit PASS (`2e307a4`).

---

## 3. Korean Vehicles, Traffic Simulation & Curbside Parking (`src/shared/Build/Streetscape/Vehicles.luau`, `src/shared/Traffic.luau`, `assets/blender/life/*`)

### Contract
- **9 Brand-Free Korean Blender Vehicles (`39e0da1`, ACCEPTED in `verdict_life_5`)**:
  - `compact`, `sedan`, `suv`, `van`, `porter`, `compact_box`, `crossover`, `shuttle`, `cargo_box` generated deterministically by `assets/blender/life/build_vehicles.py` (Blender 5.2.6 LTS, meter units, pivot ground center `(0,0,0)`).
  - LOD0 = exactly 6 mesh instances (`Body`, `Glass`, `Lamps`, `Wheel_FL`, `Wheel_FR`, `Wheels_Rear`), LOD1 = 1 combined instance. Neutral white paintable `Body` tinted by `Color`, dedicated `Lamps` surface toggled to `Neon` at night, blank `520x110 mm` plates, zero logos.
  - All 18 GLB SHA-256 hashes synced in `docs/scene1/uploads_life.md` (blocked only on owner `upload_directories` permission per `upload_note`).
- **Strict 1:1 Mapping & Public API (`Vehicles.luau`)**:
  - `Vehicles.templateNameFor(kind, lodRank)` strictly returns only that class's own template (`Car_<Kind>` / `Car_<Kind>_LOD1`), never cross-mapping classes.
  - `Vehicles.parkedVehicle(kind, colorSeed, cf, parent?, lodRank?)` shared public API used by lane `nature` and curbside placement (`<= 6` parts LOD0 fallback, `1` part LOD1 fallback).
  - **Curbside Parking (`6f9a2c3`, Pass 4 template filter)**: `Vehicles.planCurbParked()` & `Vehicles.buildCurbParked()` / `Vehicles.ensureCurbParked()` read lane `street`'s `Data/Streets` & `Data/RoadNetwork` to parallel-park Korean cars along both kerbs of `SchoolEast` (강남1길) and `SouthLane`, and one kerb of `SchoolSouth`, `Gangnam6Gil`, and `Gangnam7Gil`, while enforcing hard exclusions: `±9.5 m` from every crosswalk, `±7.5 m + halfW + sidewalk` from every intersection/corner, `7.5 m` from every `RoadNetwork` driveway/alley mouth, `z ∈ [-8, +19]` clear in front of the school gate, generous spacing (`spec.L + 2.0 + ...`, min center distance `6.8 m`), and zero parking on 4-lane `SchoolNorth`. Filters `CURB_KINDS` to kinds with an imported 3D mesh template (`Vehicles.templateNameFor(k, 3) ~= nil`) whenever any exist, eliminating cuboid fallback boxes beside 3D mesh cars.
- **Traffic Simulation (`Traffic.luau`, `--!strict`, `--!native`)**:
  - Explicit state machine: `"cruise" | "school_slow" | "yield_cross" | "yield_car" | "yield_player"`.
  - Prefers available 3D mesh templates in `pickKind(seed)` (weighted proportionally across kinds where `Vehicles.templateNameFor(k, 3) ~= nil`, falling back to full 9-kind weights only when no mesh templates are imported).
  - dt-independent kinematics (`safeDt = math.clamp(dt, 0, 0.08)`), lane offset tightened on 8–12 m collector roads (`1.38 m`) to guarantee lateral clearance from curbside parked cars, wheel spin (`movedM / wheelRadiusM`), front-wheel steering (`steerRad`), brake lights, turn signal blinkers, night `Lamps` mesh switching, and complex gate barrier arm animation (`GateBarrierArm` tag).
  - Reusable spatial hash (`gridCells`, `activeGridKeys`, zero hot-path table allocations), single `workspace:BulkMoveTo`, capped by `Quality.limits().maxCars` (`56 / 34 / 18`), explicit `Traffic.stop()` cleanup.

### Threat Check
- *Failure mode*: Parked car blocks crosswalk, school gate, driveway, or collides with moving lane traffic.
  - *Mitigation*: Pure deterministic planner `Vehicles.planCurbParked()` checks all 5 exclusion rules (crosswalks, street intersections, school gate zone, `RoadNetwork` mouths, 6.8 m min car center spacing); `Traffic.luau` lateral lane offset (`1.38 m`) leaves `> 0.30 m` clear gap from curb cars (`3.52 m`).
- *Failure mode*: Per-frame GC spikes from traffic grid or CFrame table creation.
  - *Mitigation*: All arrays (`allParts`, `frameCFrames`, `carPos`, `carDir`, `blockedBy`, `gridCells`, `activeGridKeys`) are pre-allocated and reused via `table.clear`.

### Sign-off
- `--!strict` + `--!native` clean, `stylua --check` PASS, `selene` 0 errors / 0 warnings, `qa/test_life_vehicles.py` PASS.

---

## 4. Pedestrians — Standard R15 Rigs, `Animator` & Animation Graphs (`src/shared/People/*`, `src/client/People/*`)

### Contract
- **Standard R15 Rigs (`src/shared/People/Archetypes.luau`, commit `5eb404c`, `verdict_life_3`)**:
  - Replaces legacy part-assembled figures with standard R15 `Model` (`PrimaryPart = HumanoidRootPart`, `Humanoid` with `RigType = R15`, `Animator`, all 15 R15 `Part`s + all 15 `Motor6D` joints + welded role accessories via `WeldConstraint`).
  - Four ordinary Korean neighbourhood archetypes with zero real likeness/brands: `"pupil"` (~1.34 m, backpack + optional yellow cap), `"parent"` (~1.68 m, cardigan/coat + optional tote), `"elder"` (~1.62 m, muted jacket/vest + silver hair + optional market tote), `"shopkeeper"` (~1.67 m, apron).
  - Physics solver stripped (`HumanoidRootPart.Anchored = true`, limbs `Massless = true, CanCollide/CanTouch/CanQuery = false`, `DisplayDistanceType = None`, `EvaluateStateMachine = false` + unused states disabled) for cheap 56-agent pooling.
  - Exact foot-to-ground calibration (`hipHeightStuds = 0.790 * scale * SPM`, `rootOffsetStuds = 0.960 * scale * SPM`) so feet touch pavement flush at local `Y = 0`.
  - Instance budget: 17–18 Parts / 37–39 Instances per rig; **~985 Parts / ~2,140 Instances** for 56 pooled rigs, with only **56 `HumanoidRootPart`s** moved per frame via a single `workspace:BulkMoveTo` (down from 672 parts!).
- **Animation Graph Contract & Active Runtime Mode (`src/shared/People/AnimGraph.luau`, `verdict_life_7`)**:
  - Uses `Animator:LoadAnimation` exclusively.
  - **Honest current state**: Because no Animation Graph asset has been authored and published to Roblox yet (`upload_directories` / Studio Graph Editor authoring belongs outside lane `life`), runtime currently executes in **`"r15"` fallback mode** driving official Roblox stock R15 animation tracks (`507777826` walk, `507766388` idle, `507770239` wave, `507770677` talk) through `Animator:LoadAnimation` with fade blending and stride-matched `AdjustSpeed`.
  - Ready-to-wire Animation Graph contract (**5 parameters, <= 8 limit**): once a published Animation Graph ID is supplied via `workspace:GetAttribute("PedestrianAnimGraphId")` or `ReplicatedStorage.AnimGraphs.PedestrianGraph`, `AnimGraph.new` automatically switches to `"graph"` mode and drives:
    1. `speed` (`number`, m/s >= 0)
    2. `state` (`number`, `0=wait, 1=walk, 2=look_around, 3=talk, 4=wave, 5=shop_idle`)
    3. `lookYaw` (`number`, rad `[-0.85, 0.85]`)
    4. `isTalking` (`boolean`)
    5. `isWaving` (`boolean`)
  - **Zero foot sliding**: `walkTrack:AdjustSpeed(math.clamp(speedMps / (1.42 * heightScale), 0.2, 2.5))` keeps stride length locked to ground displacement (to be confirmed in `integ` playtest).
- **Crowd Simulation (`src/client/People/Crowd.luau`, `--!strict`, `--!native`)**:
  - Explicit 7-state machine: `"walk" | "wait_cross" | "look_around" | "cross" | "talk" | "wave" | "shop_idle"`.
  - Smooth dt-independent angular-rate-limited turning (`MAX_TURN_RATE = 4.6 rad/s`), zero-allocation intrusive spatial hash (`gridCells`, `gridNext`, `activeGridKeys`) for pedestrian avoidance & neighbor waving, `CrossingState` integration so Traffic cars yield to crossing pedestrians, distance `Animator` LOD (`anim:pause()` beyond `pedAnimDistM`), and explicit `Crowd.stop()` teardown.

### Threat Check
- *Failure mode*: 56 `Humanoid` instances trigger expensive server/client physics or nameplate rendering.
  - *Mitigation*: Client-only pooled rigs, `Anchored` root + `Massless`/`CanCollide=false` limbs, `DisplayDistanceType = None`, `EvaluateStateMachine = false`, distant `Animator` paused, `BulkMoveTo` moves only 56 root parts.
- *Failure mode*: Non-finite `dt` or `speedMps` breaks `AnimationTrack:SetParameter` or `AdjustSpeed`.
  - *Mitigation*: `safeDt = math.min(dt, 0.1)`, `sanitizeNumber` guards NaN/Inf in `AnimGraph.luau`, and all `SetParameter` calls are pcall-wrapped without hot-path closure allocation.

### Sign-off
- `--!strict` + `--!native` clean, `stylua --check` PASS, `selene` 0 errors / 0 warnings. Live 56-person playtest frame-time delta requires `integ` playtest run (`Crowd.stats()` reports `total, visible, animating, crossing, instances, avgStepMs`).

---

## 5. Vacant Lots & Shophouse Rear/Side Yards (`D2` / `empty_life`: `data/observations/vacant_lots.json`, `src/shared/Data/VacantLots.luau`, `src/shared/Build/Kits/VacantLots.luau`)

### Contract
- **Observation & Grounding (`data/observations/vacant_lots.json` → `src/shared/Data/VacantLots.luau`)**:
  - Covers **118** strictly non-overlapping bare parcels inside `DistrictBounds` (`12,541.0 m²` total): all **15** named `empty_life` lots (including `255-5` 1,353 m² open compacted gravel plaza parking, `254-4` + `254-5`, `759-3`, `759-10`, `291-14`, `315-15`, `241-17`, `280-13`, `288-5`, `759-7`, `234-1`, `242-8`, `253-2`, `775-10`) plus **103** clean infill/buffer/shophouse yards.
  - **19 lots** (all **15/15** named lots + `759-10` sub-pads `yard_043`/`yard_071` + `산83임` `yard_108`/`yard_109`) are directly verified against Naver Road View 2026-04 panoramas (`verified = true`, pano IDs logged in `vacant_lots.json`); remaining 99 buffer strips and rear shophouse yards are honestly marked `verified = false` (zero invented buildings, shop names, or logos).
  - Removed **22** conflicting draft yards that overlapped D1 neighborhood parks (`254-2`, `320-1`), `SouthJunctionStreet` (`4cab283`), `MissingBarrierBlocks` (`7f8be1a`), `BuildingPlacement`-shifted buildings, or `Streets`/`StreetsJeongha`/`RoadNetwork` carriageways/sidewalks.
- **Kit (`src/shared/Build/Kits/VacantLots.luau`, `--!strict`)**:
  - Single-line `integ` hook: `VacantLots.build(parent: Instance): (Model, number)` (idempotent; replaces existing `VacantLots` child if present).
  - Real road-view-matched variants strictly obeying `PAD_Y = 0.076 m` (`GREEN_PAD_Y = 0.072 m`, above `CadastralGround` `0.03–0.06 m`, below road asphalt `0.14–0.18 m`):
    - Open compacted gravel car parks (`255-5` 4-row dense parking plaza with no enclosing fence & NW recycling cage; `254-4` unpaved gravel/grass parking + north grassy berm, reeds & May trees; `280-13` west tall reeds + east sandy-gravel parking; `291-14` open gravel back-row parking; `288-5` narrow gravel parking alley; `759-3` motel gravel parking with low stone planter; `759-10` wide gravel lot with green wire-mesh fence only along back hillside edge).
    - Open concrete/commercial yards (`759-7` brand-free self-service car-wash bays with steel canopy & translucent blue shade roof; `253-2` open concrete alley with brick road aprons).
    - Real neighborhood gardens (`241-17` open black-mulch vegetable patch + blue 200L water drum; `315-15` May lawn + narrow garden rows + black mini-hoophouse + south stone retaining curb & welded silver pipe railing).
    - Boundary/strip lots (`234-1` red-brick boundary wall + May trees; `242-8` open grass/gravel strip; `775-10` brick parking apron + weathered white container + grassy hillside trees; `254-5` open dirt/gravel side yard; `산83임` staked grass strips).
    - **34** `buffer_green_strip` parcels (VWorld `공`/`임`/`답`): early-May grass + granite curb + welded natural grass tufts + real `MeshTemplates` trees (zero AC units/gas cylinders on greenbelts).
    - **65** `shophouse_yard` parcels (`대`): worn concrete pad + AC unit, crates/planters, optional gas cylinder (`>= 45 m²`), welded May grass tufts (8–9 parts/yard).
  - **Welded 1-part prototypes (`Dress.weld`)**: green wire-mesh fence panels, 3-rail silver pipe railings, 4-blade May grass/weed tufts (no cartoon spheres), and 5-blade tall reed clumps are each unioned once and cloned, keeping worst-case part count well under `PART_BUDGET = 11500` (`<= 12,000` budget).
  - Cars spawn ONLY from uploaded 3D mesh templates (`Vehicles.templateNameFor(k, 3) ~= nil`); every part carries a `Role` attribute so `ExteriorPbr` preserves colors/materials.

### Threat Check
- *Failure mode*: Vacant lot props overlap D1 parks, landmarks, roads, sidewalks, buildings, apartment sites, or spawn cuboid fallback cars.
  - *Mitigation*: All 118 lots pass automated OBB/SAT/polygon/segment clearance checks in `qa/test_life_vacant_lots.py` against 406 `VWorldBlocks` (raw + `BuildingPlacement`-shifted), `Blocks`, 6 `MissingBarrierBlocks`, 14 `Streets`/`StreetsJeongha` (including sidewalks), 317 `RoadNetwork` segments, `Data/Sites/*.luau` pads & `EdgeParcels`, `ParkParcel`, D1 parks `254-2` & `320-1`, and `SouthJunctionStreet`; cars spawn ONLY when `Vehicles.templateNameFor(k, 3) ~= nil`.
- *Failure mode*: 118 lots exceed the 12,000-part budget or bloat Studio's 175k total part limit.
  - *Mitigation*: Welded `Dress.weld` 1-part prototypes + `PART_BUDGET = 11500` runtime guard + static budget check in `qa/test_life_vacant_lots.py` (~1,300–2,000 actual parts).

### Sign-off
- `--!strict` clean, `stylua --check` PASS, `selene` 0 errors / 0 warnings, `rojo build` PASS, `qa/test_life_vacant_lots.py` PASS (ready for `@integrator` 1-line hook in `Builder.luau`).

---

## 6. Mode 3 Self-Audit Findings & Repairs Completed

| # | Audit Finding | Severity | Fix Commit |
|---|---|---|---|
| 1 | `docs/scene1/uploads_life.md` held stale Pass 1 SHA-256 hashes after Pass 2 GLB export (`39e0da1`) due to PowerShell quoting error | Medium | `e423ede` (synced all 18 Pass 2 SHA-256 hashes + automated test check) |
| 2 | `NightLights.preview(true)` did not update `BarrierHorizon` tagged parts, leaving the 82 m perimeter barrier bright white-blue against black night sky | High | `e423ede` (`Presets.apply` syncs `BarrierHorizon` to dark blue `RGB(16, 26, 52)` at night) |
| 3 | Street lamps (`Brightness 2.0`, `Range 15 m` at `7.2–8.0 m` height) left Gangnam 1-gil asphalt pitch black (`RGB 0.1..4.7`); 136/774 lights stayed on in daytime | High | `e423ede` (upgraded `SpotLight`s + `-2.4 m` `RoLampRoadPool` + full daytime disable) |
| 4 | Preview enabled 68 lamps while Play capped `high` at 42 and toggled lights without fading (`verdict_life_6`) | Medium | `49ff714` (Play = Preview parity `68 lamps / 42 spills`, 18 m spatial fade + temporal lerp) |
| 5 | Pass 2 afternoon lighting (`Exposure 0.38, Density 0.27, Haze 2.85`) overexposed white walls/road paint and drowned aerial views in blue/lilac haze (`verdict_life_light_2`) | Medium | `6f9a2c3` (`Exposure 0.18, Brightness 3.6, Density 0.15, Haze 1.45, StartDistance 340`, neutral colors) |
| 6 | Zero parked Korean cars on Scene 1 curbs (`verdict_life_5` #3 & `critic_review.md` §4 #2) | High | `6f9a2c3` (`Vehicles.planCurbParked` / `buildCurbParked` / `ensureCurbParked` + tightened Traffic lane offset `1.38 m`) |
| 7 | Part-assembled code-posed pedestrians rejected (`verdict_life_3`) | High | `5eb404c` (standard R15 rigs + `Animator` + `AnimGraph` 5-param controller + speed-matched stride + zero-alloc crowd) |
| 8 | `Quality.startMonitor()` and `NightLights.start()` lacked explicit `stop()` cleanup paths (`ENGINEERING.md`) | Medium | `e423ede` (`Quality.stopMonitor()`, `NightLights.stop()`) |
| 9 | `NightLights.considerShopGlass` matched parked car cabin glass (`CarGlass` / `ParkedCarMesh` in `CurbParkedVehicles`), turning parked cars into glowing neon shop windows with `RoNightShopSpill` lights | Critical | Pass 4 (`isVehicleOrPedPart` guard rejecting `Car*`/`Scooter*` roles & `CurbParkedVehicles`/`TrafficLocal`/`PeopleLocal`/`CurbCar_`/`ParkedCar_`/`Car_` ancestors + reliable `Glass`/`SmoothPlastic` ground-floor storefront detection) |
| 10 | `round_2150b` white asphalt was a road fault (`integ 4fae1de` fixed to grey `58,60,65`); on grey roads (`road_check_2150b`) Day Pass 3 is spot-on while `v02/v03` night stacked lights still clipped white walls (79%) & shopfronts (29%) (`verdict_life_9`) | Critical | Merged `integ/scene1` (`1c8bec2`), restored exact Day Pass 3 (`Exposure 0.18 / Brightness 3.6 / Ambient (114,116,120)`), and calibrated Night Pass 4 for grey asphalt (`Presets.luau` `Brightness 0.65 / Exposure 0.10 / Ambient (48,56,76) / OutdoorAmbient (64,78,108) / Bloom 0.18@1.45` + `PerimeterBarrier` Neon `RGB(14,24,48)`; `NightLights.luau` `SpotLight 152° R=54 B=1.65..1.95`, `RoLampRoadPool R=46 B=0.68..0.78`, 5 trimmed `RoNightStreetPools R=46 B=0.62..0.72`, `RoNightShopSpill R=30 B=0.68`, warmer amber `SHOP_GLASS_GLOW`) |
| 11 | Primitive cuboid fallback cars spawned beside 3D mesh cars while upload permission was pending (`round_2150` visual critic & `verdict_life_8`) | High | Pass 4 (`Vehicles.planCurbParked`, `Vehicles.parkedVehicle`/`Vehicles.car` car-park API, and `Traffic.pickKind` sample exclusively from kinds with `Vehicles.templateNameFor(k, 3) ~= nil` when available + generous `6.8 m` min spacing; `templateNameFor` itself stays strictly 1:1) |

---

## 7. Round 3 — F1 Life & Driving Polish (`Crowd.luau`, `Vehicles.luau`, `Traffic.luau`, `Drive/*`, `DriveService.luau`, `DriveClient.luau`, `Hud.luau`)

### Deliverables & Architecture
1. **Pedestrians react to cars & horns (`src/client/People/Crowd.luau`, `src/shared/Traffic.luau`, `src/shared/Drive/HornSignal.luau`)**:
   - Added zero-allocation scalar vehicle hazard buffers (`MAX_HAZARDS = 96`) populated every frame from `Traffic.writeHazards(...)` (moving ambient `TrafficLocal` cars) and cached `DriveRig` player cars (`CollectionService` add/remove listeners with `WaitForChild("Chassis", 10)` replication safety).
   - Added `"yield_car"` state + horn listener (`HornSignal.onClientHorn` + `workspace` `RoLastHornSeq` server attribute + `Crowd.triggerHornAt(posStuds)`):
     - Crosswalk curb (`wait_cross`): holds at curb and watches approaching moving cars instead of stepping into their path.
     - Crossing (`cross`): hurries clear (`1.68×` speed) when a car approaches or steps back onto near curb if `crossT < 0.24` with an imminent threat.
     - Sidewalk/idle (`walk`/`talk`/`shop_idle`/`look_around`/`wave`): steps sideways out of approaching vehicle paths (`MAX_CAR_DODGE_M = 1.35 m`), turns to watch the car pass, and smoothly returns with anti-oscillation cooldown.
     - Horn blast (`H`, range `18 m`): nearby pedestrians immediately turn toward the honking car, hurry clear if crossing, or sidestep clear if close (`< 10.5 m`).
   - `Crowd.stats()` now also exposes `reacting`, `hazards`, `hornReactions`, and `carReactions` (all existing fields preserved).
2. **More Korean neighborhood car kinds (`Vehicles.luau`, `Traffic.luau`, `Rims.luau`, `Tuning.luau`, `DriveService.luau`, `DriveClient.luau`)**:
   - Added `"taxi"` (`Car_Taxi`) alongside the 9 existing kinds (`compact`, `compact_box`, `sedan`, `crossover`, `suv`, `van`, `porter`, `cargo_box`, `shuttle`) — 10 brand-free Korean neighborhood vehicle types total.
   - Kept `Vehicles.templateNameFor(kind, lodRank)` strictly 1:1; added `Vehicles.meshTemplateFor(kind, lodRank)` and `Vehicles.attachVariantTrim(...)` so kinds without a dedicated Studio GLB still render on smooth 3D meshes (`Car_Sedan`/`Car_SUV`/`Car_Porter`) scaled to exact per-kind proportions with PBR `SurfaceAppearance` tinting (both Edit/Build and Play/Runtime via donor cloning) and ultra-lean trim (`+1` `TaxiCap` `"택시"`, `+1` `CargoBox` white enclosed 1-ton bed on undistorted `1.96 m` Porter cab, `+2` `ShuttleBeacon` + `ShuttleBelt` on yellow academy vans — ~100–130 parts total across the whole map, zero primitive cuboid boxes, zero brand logos/plates).
   - Expanded `Rims.SPECS` to all 10 kinds so `RimSpin` turns all 4 wheels on every drivable & traffic car; added `Tuning.forKind(kind)` handling feel and `Tuning.labelFor(kind)` Korean labels on `DrivePrompt` and `DriveHud`.
   - `DriveService.start(district)` now calls `Vehicles.ensureCurbParked(district)` server-side before scanning `ParkedCarMesh` so curb-parked vehicles (`taxi`, `shuttle`, `cargo_box`, `van`, `porter`, `compact`, etc.) are drivable by players too, and `TrafficLocal(56)` spawns all 10 kinds on the roads.
3. **Horn `H` confirmed (`HornSignal.luau`, `DriveClient.luau`, `DriveService.luau`)**:
   - Preloads horn/engine/skid/door sounds (`SOUNDS.horn = rbxassetid://9113019260`, `Volume = 0.85`, `TimePosition = 0` retrigger with `0.35 s` cooldown).
   - Guards `H` with `if processed or UserInputService:GetFocusedTextBox() ~= nil then return end` and `activeChassis ~= nil` (zero conflict with chat/UI/playground).
   - Added clickable `DriveHud.Speed.HornButton` with amber pulse feedback (`"H 경적 ♪"`), client API `DriveClient.honk()` / `DriveClient.state()`, Play-test hook `workspace:SetAttribute("RoTestHonk", ...)`, same-frame `HornSignal.emitClientHorn(...)` for `Crowd`, and server `Remotes.DriveHorn` RemoteEvent validation + rate-limiting + `FireAllClients` broadcast + `car`/`workspace` horn attributes (`HornAt`, `HornCount`, `RoLastHornPos/Time/Seq`).
4. **HUD clock lag fix (`src/client/Hud/Hud.luau`)**:
   - Replaced the `task.wait(5)` polling loop with event-driven updates connected to `Lighting:GetPropertyChangedSignal("ClockTime")`, `workspace:GetAttributeChangedSignal("ClockOverride")`, and `workspace:GetAttributeChangedSignal("TimePreset")` (with clean `Destroying` disconnect, floating-point minute rounding `+1e-4` so `17.4` renders `17:24`, and `lastClockText` deduplication for zero FPS impact).

---

## 8. Round 4 — F2 Rain & Wet Road, Sound by Place, Small Street Motion (`Weather/RainWeather.luau`, `Audio/PlaceZones.luau`, `Audio/Soundscape.luau`, `Nature/SeasonVFX.luau`, `Nature/FoliageWind.luau`, `StreetMotion.luau`)

### Deliverables & Architecture
1. **Rain & wet road (`src/client/Weather/RainWeather.luau`)**:
   - Defaults cleanly to first-week-of-May clear weather (`"clear"`); listens to `workspace` attributes `WeatherPreset` (`"clear" | "rain"`) and backward-compatible `WeatherOverride`.
   - When `"rain"`:
     - Camera-local lightweight `RainStreaks` (`VelocityParallel` + `Squash = 2.8`), soft `RainMist`, and `GroundSplashes` (all built-in Roblox textures, quality-tier scaled, automatically suppressed indoors via `Bounds.verdict`).
     - Overcast atmosphere & sky: dedicated client-only `RoRainColorCorrection` (`Saturation -0.18, Brightness -0.04, Contrast +0.06, cool slate tint`) + overcast `Clouds`/`Atmosphere`/`EnvironmentSpecularScale` synced safely alongside server `DayCycle`.
     - Reversible wet road & sidewalk sheen: async chunked scan of horizontal asphalt/sidewalk surfaces snapshots exact original `{ color, reflectance, material, materialVariant }` before darkening/sheening, plus 14 pooled camera-local glossy road puddles (`SmoothPlastic`, `Reflectance = 0.64`, `Transparency = 0.50`, raycast from `Y = 1.6 m` below tree canopies so puddles work at ground and aerial views without particle occlusion or part-budget bloat).
   - On `"clear"` or `RainWeather.stop()`: restores every saved road/sidewalk part bit-for-bit (`Color`, `Reflectance`, `Material`, `MaterialVariant`), hides puddles, disables emitters & `RoRainColorCorrection`, and restores `Presets.apply(Lighting.ClockTime)` with zero permanent corruption.
2. **Sound by place (`src/client/Audio/PlaceZones.luau`, `src/client/Audio/Soundscape.luau`, `src/client/Audio/init.luau`)**:
   - Eliminated duplicate legacy `Sound` loops from `SeasonVFX.luau`; consolidated 100% of ambient audio into the modern Roblox **Audio API** (`AudioPlayer` / `AudioFader` / `Wire`), using only Studio-verified ProSoundEffects IDs (`9117064941`, `9116970949`, `9112765439`, `9116258071`, `9112771906`, `9112758136` [63.2s market hum], `9112854440` [55.9s spring rain], `9112889082`, `9119081659`, `9125491820`, `9118780128`, `9114295858`).
   - 5 spatial Jeongha-dong sound zones (`"school"`, `"commercial"`, `"apartment"`, `"park"`, `"perimeter"`) with smooth `16 m` distance crossfading, indoor EQ/reverb attenuation, spring rain crossfade, `workspace:SetAttribute("RoAudioZone", zone)`, and `Soundscape.currentZone()` / `Soundscape.stats()`.
3. **Small street motion — leaves, signs, laundry (`src/shared/Nature/FoliageWind.luau`, `src/shared/Nature/SeasonVFX.luau`, `src/client/StreetMotion.luau`)**:
   - `FoliageWind.luau`: extended beyond `WindCanopy`/`WindGrass` tags to also discover untagged `District` tree `MeshPart`s (`LaneTree`, `SouthRoadTree`, `VacantTree`, `ParkTree`, `ForestTree`, `Tree_*`), boosts gusts during rain (`1.65×`), restores exact origin `CFrame` on `cleanup()`, and exposes `FoliageWind.stats()`.
   - `SeasonVFX.luau`: camera-local early-May green leaf drift (`MayLeafDrift` / `MayGreenLeaves`, indoor-suppressed, zero cherry blossoms/autumn leaves) + `SeasonVFX.stats()`.
   - `StreetMotion.luau` (`--!strict`, `--!native`): 20 Hz single-`BulkMoveTo` motion controller strictly culled to `55 m` + camera frustum: gentle breeze sway on `LandmarkBlade` signs, `AwningValance`/`AwningFabric` awnings, streetlight `Banner`s, and playground/school `Flag`s, plus up to 12 client-only residential 2F–3F balcony laundry lines (`BalconyLaundry_*`, mounted `0.54 m` above horizontal balcony rails on twin posts so cloths hang clear above rails with zero collision/server-part cost), exact `origin` restore on `stop()`, and `StreetMotion.stats()`.
