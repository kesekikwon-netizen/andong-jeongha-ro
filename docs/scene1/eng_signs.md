# Engineering Notes — Lane `signs` (Scene 1 & Full Barrier Expansion)

Standard: `ENGINEERING.md` (Mode 1, Domains A, C, D, E) + `verdict_signs_1` + `owner_review_1`.

---

## 1. `Scene1Types` + `Scene1Validator` (`src/shared/Build/Signs/Scene1Types.luau`, `Scene1Validator.luau`)

### Contract
- **Responsibility**: Define all shopfront, sign, awning, and window-treatment types once (`Scene1Types`), and validate every shopfront record before geometry creation (`Scene1Validator`).
- **Dependencies**: `Scene1Types` -> none (pure types). `Scene1Validator` -> `Scene1Types` only. No circular requires.
- **Failure cases**:
  1. Unverified building (`verified = false`) carrying non-empty sign text -> rejected as hard error and forced to neutral front (shutter/curtain/frosted film).
  2. Any telephone or mobile number (`010-...`, `054-...`, `XXX-XXXX`, `XXX.XXXX`) in sign text, subText, awning text, posters, or panels -> rejected as hard error (`containsPhoneNumber`); runtime fallback strips digits (`stripPhoneNumbers`) and substitutes `redactedPhoneLine = true` (unreadable decorative dash bar of matching size & colour).
  3. Sign horizontal/vertical span extending outside its parent wall or carrying `NaN`/`Inf`/negative dimensions -> flagged and clamped inside wall bounds (`clampSignBounds`).

### Threat Check
- **Exploits / Privacy**: Refuses private mobile and landline numbers statically (`validateCatalog`) and at runtime (`stripPhoneNumbers`). Rejects `NaN`, `Inf`, and out-of-range Color3 channels.
- **Cost**: O(S) per building (S <= 6 signs), zero per-frame allocations.
- **Life cycle**: Pure stateless functions; no instances or connections created.

### Sign-off
- `Scene1Validator.validateProfile`, `containsPhoneNumber`, and `clampSignBounds` guarantee zero phone numbers, zero invented names on unverified shops, and finite wall-clamped geometry across all 407 buildings.

---

## 2. `Scene1ShopData` (`src/shared/Build/Signs/Scene1ShopData.luau`)

### Contract & Threat Check
- Data only (curated profiles for Gangnam 1/5/6/7-gil + complex commercial strips + automatic 407-building resolver). Validated via `Scene1Validator.validateCatalog` (0 errors, 0 phone numbers).

---

## 3. `Scene1SignKit` + `Scene1Shopfront` (`src/shared/Build/Signs/Scene1SignKit.luau`, `Scene1Shopfront.luau`)

### Contract
- **Responsibility**: Build architectural 3D signage (channel letters, flex-face lightboxes, projecting corner signs, window lettering panels, banners, standing A-frames, awning text, nameplates) with Korean typography weight/spacing and night-lighting tags; recessed 1F shopfront window depth, warm lighting, curtains/shutters/frosted film, posters, awnings, and outside goods; plus apartment complex painted wall graphics/lobby `DongSign` (`upgradeApartmentBoards`) and school name boards (`upgradeSchoolBoards`).
- **Dependencies**: `Scene1SignKit` -> `Scene1Types`, `Scene1Validator`, `Geometry`, `Config`. `Scene1Shopfront` -> `Scene1Types`, `Geometry`, `Config`. Invoked by `Details/SignDetail.luau` and `Signs/SignSurface.luau`.
- **Failure cases**:
  1. Legacy `Shophouse` flat boards (`ShopSign*`, `SubShopSign*`, `Awning*`, `VerticalSign`) colliding/z-fighting with new 3D signs -> stripped before building new signs; non-street rear/side signs omitted.
  2. Shopfront window depth colliding with enterable `interiorKind` interiors -> checks `model:GetAttribute("interior")` / `ShopFloor`; enterable shops keep open sightlines and receive only ceiling light/thin trim.
  3. Piloti driveways (`piloti = true`) or tiny walls (`< 4.5 m`) -> skips awnings/standing signs/outside goods that would intrude on vehicle or pedestrian clearance.

### Threat Check
- **Exploits / Bad Data**: Text-only SurfaceGuis from verified data tables (no user input, no logos, no phone numbers); dimensions clamped via `Scene1Validator`.
- **Cost**: Small trim/bracket/interior display parts set `CanCollide = false`, `CanTouch = false`, `CastShadow = false`; single SurfaceGui per sign face with native `SurfaceGui.MaxDistance` culling (`90` posters/plates/A-stands, `160–180` window lettering/banners, `220–260` fascia/projecting signs, `450–600` school/apartment boards) and capped `CanvasSize`. Per `verdict_signs_1`, custom Luau `Scene1SignCuller` is omitted because native C++ `SurfaceGui.MaxDistance` handles distance culling without per-frame Luau overhead; revisit only if a 407-building MicroProfiler capture shows a measurable gain.
- **Life cycle**: All created parts parented to the building `Model` so destroying or streaming out the building cleanly frees all children; returns explicit `Cleanup()` handle for tests.

### Sign-off
- `Scene1SignKit` and `Scene1Shopfront` guarantee collision-free placement, zero phone numbers, resolution-independent `SurfaceGui` sizing (`UIPadding` + `TextScaled` + `UITextSizeConstraint`), `NightLights` tag integration (`SignSurfaceFixed`, `NightLens`, `NightLight`), and automatic streaming cleanup.

---

## 4. `owner_playground` — `PlaygroundTypes`, `ParkParcel`, `ParkGround` (`src/shared/Build/Playground/*.luau`)

### Contract
- **Responsibility**:
  - `PlaygroundTypes.luau`: Single source of truth for `EquipKind`, `ParkZoneLayout`, `ZoneRect`, `GateSpec`, `ATTR`, `ROLES`, `CHILD_NAMES`, and `LIMITS` shared across builders (`ParkGround`, `CastleSlides`, `SwingsAndRides`) and runtime (`PlaygroundServer`, `PlaygroundClient`, `PlaygroundPlaytest`).
  - `ParkParcel.luau`: Exact 4-vertex convex park parcel (`CadastralLand_park`, `x 70.3..115.8`, `z 104.7..181.8`, `2,345 m²`, `+6.587°`) verified against `CadastralGroundData.luau`, providing O(4) allocation-free `containsPoint`, `containsRect`, `signedInsetDistance`, `clampPoint`, coordinate transforms, and non-overlapping `getZoneLayout()`.
  - `ParkGround.luau`: Builds Commit 1 ground layers strictly inside `CadastralLand_park` — flowing organic EPDM rubber pads and walkable mounds (`Y = 0.088..0.102m`), curving walkway, low perimeter fence + hedge with 2 wide walkable gates (`3.6m`), 11 perimeter young shade trees, parent shade pergola, 6 seatable benches, dual-height drinking fountain, 8 night-tagged park lamps, and a Korean rules notice board.
- **Dependencies**: `PlaygroundTypes` -> none. `ParkParcel` -> `CadastralGroundData`, `PlaygroundTypes`. `ParkGround` -> `Config`, `Geometry`, `ParkParcel`, `PlaygroundTypes`. No circular requires.
- **Failure cases**:
  1. Equipment or ground disc spilling onto `SouthLane` red sidewalk, east inner road (`보행자도로`), or Hyeonjin 302/301 -> prevented by `ParkParcel.containsPoint` / `containsRect` / `signedInsetDistance` guards (`>= 0.75m` ground, `>= 1.05m` fence, `>= 2.0m` trees, `>= 2.44m` equipment zones).
  2. `ExteriorPbr` overwriting vibrant EPDM rubber or playground colors -> every part carries `Role = PlaygroundTypes.ROLES.*`, which `ExteriorPbr.apply` explicitly preserves.
  3. Notice board / gate arch `SurfaceGui` text collapsing or carrying phone numbers -> `TextWrapped = true` set strictly BEFORE `TextScaled = true`, 1:1 `CanvasSize` aspect ratio, `LightInfluence = 0.85..0.88`, zero telephone numbers.

### Threat Check
- **Exploits / Bad Data**: `ParkParcel.signedInsetDistance` and `clampPoint` explicitly reject `NaN` / `Inf` (returning `-math.huge` or parcel centroid); `PlaygroundTypes.LIMITS` defines hard bounds (`MAX_INTERACT_DISTANCE_STUDS = 24`, `SWING_MAX_ANGLE_DEG = 55`, `MAX_TOTAL_PARTS = 3000`) enforced server-side by `PlaygroundServer`.
- **Cost**: `ParkParcel` edge tests are O(4) native math with zero heap allocation; `ParkGround` builds ~290 parts with `CastShadow = false` on flat EPDM/path/fence/lamp trim and `MaxDistance` culling on the 2 park `SurfaceGui` boards.
- **Life cycle**: All `ParkGround` instances live under `JeonghaParkPlayground/ParkGround` so destroying or rebuilding `District` frees everything cleanly; zero runtime connections created.

### Sign-off
- `PlaygroundTypes`, `ParkParcel`, and `ParkGround` guarantee strict `CadastralLand_park` containment, zero inter-zone overlap across Commit 1 and Commit 2 zones, `ExteriorPbr` color preservation, readable Korean signage with zero phone numbers, and lean part count (~305 of 3,000 budget).
- **Commit 2/3 contract & ground readiness**: Extended `PlaygroundTypes.luau` with `CHILD_NAMES` (`SEAT_PREFIX`, `PUSH_TRIGGER`, `BOUNCE_PAD`, `TROLLEY`, `TOUCH_PAD`, `TOUCH_START`, `BEAM`, `DECK`), `EQUIP_IDS`, `ATTR` (`BOUNCE_APEX_M`, `SPIN_MAX_RAD_S`), and `LIMITS` (`SEESAW_MAX_ANGLE_DEG=22`, `TODDLER_SWING_MAX_ANGLE_DEG=35`, `MERRY_MAX_SPIN_RAD_S=2.6`, `TRAMPOLINE_MIN/MAX_APEX_M=1.8..2.4`). Refined `ParkGround.luau` with tailored EPDM cores for `zipLineZone`/`seesawZone`/`activeZone`/`toddlerZone` plus a low colorful safety curb framing `toddlerZone` with two 2.6 m walkable openings (`toddlerGateNorth`, `toddlerGateEast`). Staged 4 game-ready Blender GLBs (`<= 4,000` tris each, SHA-256 logged in `docs/scene1/uploads_signs.md`).


## 5. `D1` Parks 254-2 & 320-1 Survey & Contract (`Park_254_2`, `Park_320_1`)

### Survey & Provenance (`verified = true`, Naver Road View 360° verified)
- **정하동 254-2 (`Park_254_2` — 강남1공원 / 정상택지1공원, `강남4길 17`)**:
  - VWorld GIS `CadastralGroundData.luau` 6-vertex chamfered rectangle (`+6.554°`, `x 162.8..217.5, z -184.5..-139.9`, ~1,999 m²).
  - Road view panos inspected: `9_f2ThcuEz89r5SUdH6gtA`, `0J4OFNjJvBBtdoXPJANTBg`, `OOHzlU0my0J4A06TZFSZ8g`, `i92jBGAUfRgeMFa-c9CLHA`, `1Ehrp3lkDV1PU9BLV5aLfw`, `kqtX3A9y_i3yhVOZl-Jj7w`, `wJJEwJkdpUsyuQ8i_WYvJw`, `_W4DHfPauh8qIaYocnMXMA`, `_seLC6ykpN39x4F3GiFgQQ`, `MZalrQbcbD4wQoZLuFtyNw`, `Sd_3lGj67kbVFHuaXVdwLA`, `y15peSk-XvkHxXhxqjVIQw`.
  - **Existing building overlap resolved**: `vw-102-016358` (`강남4길 13`, red-brick house with `BuildingPlacement` `dx=0.59, dz=-0.07`, local `lx [1.05..14.56], lz [28.21..39.07]`) is strictly excluded (`lx [-0.5..15.8], lz [26.8..40.5]`) across all zones, fences, trees, paths, and server clamps.
  - **Verified real features**: bright green welded wire-mesh perimeter fence (`메쉬펜스`), north/east pine-tree earthen berms with mature Korean red pines (`소나무`) and early-May deciduous trees, north red-brick entry walk (`강남3길`), south open main gate (`강남4길`), traditional Korean octagonal wooden pavilion (`팔각정자`) with dark tiled roof, large oval sand playground court (`모래 놀이터`) with concrete curb, multi-tower combination playset (teal pyramid roof + pink/lavender dome roof, rainbow crawl tunnel, orange/blue striped tube slide, blue double wide slide, orange curved slide), silver A-frame 2-seat swing set with back safety rail, seesaw, spring rider, sand play spot, outdoor fitness machines, cream/blue-roof small park utility shed (east of `강남4길 13`), east recycling shelter & clothing bin, yellow Earthquake Emergency Assembly sign (`지진 옥외대피장소 / 강남1공원`) + blue road address plate (`강남4길 17`), dark wooden notice board (0 phone numbers, 0 logos/faces).
- **정하동 320-1 (`Park_320_1` — 강남3공원 / 정상택지3공원, `강남11길 2`)**:
  - VWorld GIS `CadastralGroundData.luau` 9-vertex convex fan polygon (`-20.437°` along NE edge, `x 424.6..488.2, z 155.4..202.2`, ~1,868 m²), zero overlapping buildings.
  - Road view panos inspected: `Hf5S0xzEKMuC8I8UDHn4tw`, `NGQkakviV6WSu59W_gbZYA`, `aJTu22up66MUCLn3NefU0w`, `frHqQyQJG45_1ISUx2Zn0w`, `m918YaLOUFuy2RdC68Jn-w`, `_Wmdu5uOOJSA8g1BxocVEQ`, `DSeAYIdPqFHkHAVZ9IbEgA`, `0CCCZkW-5WudKjDAbQAkzw`, `4qNTgg-m0W7Kjs8znE1LZg`, `bI90gj2PVjeMP-6VG22Mbg`, `yPIWBvdxqaF_XBHGi8xNug`, `UPncLXyuHsRZA0V5ZCD08g`.
  - **Verified real features**: bright green welded wire-mesh perimeter fence, NE/east pine-tree earthen mound with embedded grey landscape boulders (`조경석`) and tall mature pines, SE traditional Korean octagonal wooden pavilion (`팔각정자`), wide west/central oval sand playground court bordered by a terracotta curved curb, twin-dome combination playset (blue dome + red dome towers, red wide double slide facing west, yellow curved slide facing NW, blue/yellow/red tube slide curving east), silver A-frame 2-seat swing set with back safety rail, seesaw, 2 spring riders, sand play spot, NE outdoor fitness terrace (4 machines), wide NW & SW open entries, yellow Earthquake Emergency Assembly sign (`지진 옥외대피장소 / 강남3공원`) + blue road address plate (`강남11길 2`), wooden park notice board (0 phone numbers, 0 logos/faces).

### Module Contract (`NeighborhoodParks.luau`, `NeighborhoodRides.luau`, `Playground.luau`, `PlaygroundServer.luau`)
- **Part efficiency**: Repeated green mesh fence panels (16 pieces -> 1 cloned `UnionOperation`), octagonal pavilion tile roof (17 pieces -> 1 `UnionOperation`), pavilion railing panels (6 pieces -> 1 cloned `UnionOperation`), curved sand-court curb ring (20 segments -> 1 `UnionOperation`), fitness frames, and tower roofs are welded via `UnionAsync` (with safe non-Studio fallback), keeping both parks lean (~350–380 parts each).
- **Wiring**: `Builder.luau` already calls `Playground.buildAll(folder)`, which invokes `NeighborhoodParks.buildPark` and `NeighborhoodRides.buildForPark` for both `Park_254_2` and `Park_320_1`; `PlaygroundServer.start` automatically discovers all 17 interactive rides across both parks and clamps exits to each park's exact polygon and surface height.
- **Safety & season**: All walkable step rises `<= 0.25m` (well under 0.45m fixed walker step); `CadastralLand_park` + sand/paths/berms guarantee 0 bare ground holes; `Nature/TreeBuilder` places May-season mature pines & mid-age deciduous trees; all parts carry `Role = PlaygroundTypes.ROLES.*`; `SurfaceGui` boards use `112px` short canvas height, `MaxDistance <= 95`, `LightInfluence = 0.88`, `TextWrapped` before `TextScaled`, 0 phone numbers/faces/logos.

---

## 6. `E1 + E2` Playable Playground Polish & Enlarged Castle (`JeonghaParkPlayground`)

### Root Causes Fixed (verified against Studio Play diagnostics `#35`)
1. **Trampolines (`Trampoline_1`, `Trampoline_2`)**:
   - Server-side `HumanoidRootPart.AssemblyLinearVelocity` writes are ignored on client-owned player characters. `PlaygroundServer.triggerTrampolineBounce` now sends `{ event = "trampolineBounce", bounceVy = vY, maxHoriz = 18, forRider = true }` to the rider while retaining server velocity for test rigs, and `PlaygroundClient.applyClientTrampolineBounce` applies `Freefall` + upward velocity (with 1-step reinforcement). Added `stepTrampoline` visual mat dip/recoil, fixed `TrampWell` < `BouncePad` layering, and added explicit `Trigger` + `ProximityPrompt` (`점프하기`) on both trampolines.
2. **Spring Riders (`SpringRider_1`, `SpringRider_2`, `ToddlerSpring_1`, + D1 park springs)**:
   - Fixed rock axis in `buildSpringData` (`axis = Vector3.new(0, 1, 0):Cross(seatFwd).Unit`, strictly perpendicular to rider facing for true forward/backward pitching; `sideAxis = seatFwd` for secondary wobble).
   - Prevented `Seat_1` drift/detachment by storing per-part rest relative CFrames (`PartOffset`) on all pivoting rides (`pivotModelGuarded` + `ensureEquipmentAligned`), clearing any `SeatWeld` before every `root.CFrame` write (`clearAnySeatWeld`), and auto-releasing any prior active ride (`skipExitTeleport = true`) when triggering another ride. Raised `Seat_1` cleanly onto the top of `SpringBody`.
   - Boosted initial mount bounce (`pitchVel = 4.8`, `rollVel = 1.5`) and added lively seated idle spring rocking + responsive W/S pumping (`SPRING_PUMP_ACCEL = 18.0`, `SPRING_MAX_PITCH_RAD = 24°`).
3. **Push-to-Turn Carousel (`MerryGoRound_1`)**:
   - Split spinning parts into a child `Deck` Model (`CHILD_NAMES.DECK`) so `Trigger` (center) and `PushTrigger` (outer rim `+1.85m`, `KeyboardKeyCode = Enum.KeyCode.F`, `Exclusivity = AlwaysShow`, `"회전무대 밀기"`) stay stationary while the deck spins, preserved distinct key/exclusivity in `ensurePrompt`, added `op == "push"` to `PlaygroundServer.handleRemote`, boosted `MERRY_PUSH_IMPULSE` (`1.35 -> 2.15`), `MERRY_RIDER_PUMP_ACCEL` (`0.65 -> 2.40`), lowered damping, and added gentle initial spin (`1.15 rad/s`) on mount.
4. **Toddler Slide (`ToddlerSlide_1`) & Castle Slides (`CastleTubeSlide`, `CastleWaveSlide`)**:
   - Added explicit `TouchPad` (`CanTouch = true`) at the top chute mouth of `ToddlerSlide_1`, `CastleTubeSlide`, and `CastleWaveSlide` (plus `TouchStart = true` on `ToddlerSlide_1` trigger, using ancestor character resolution for R15 accessories) so walking into the top of the chute slides automatically in addition to `[E]`. Raised `ToddlerRoof` clearance from `1.12m` to `2.18m` above deck.
5. **Swing Seat 1 Remount & Client Controls (`SwingNormal_1/2`, `SwingBasket_1`, `ToddlerSwing_1`, + D1 swings)**:
   - Separated passive `Seat.Occupant` auto-sit cooldown (`0.85s`) from explicit `[E]`/`start`/`tryStartForCharacter` remount (clearing `seatCooldowns[character][seat]` and checking `occupants[char]` before cooldown in `hookSeats` so immediate remount on `SwingSeat_1` never hits `seat_unavailable` or gets bounced out), added single-retry seat snap when triggering `[E]` from afar, gave gentle starting swing motion (`0.95 rad/s`) on mount, increased swing exit step (`3.0` studs), removed `Enum.KeyCode.E` from `RideDismount` in `PlaygroundClient`, and added `UserInputService` W/S/Up/Down/Space fallback alongside `InputContext`.
6. **Larger Flagship Castle (`CastleSlides.luau`, `ParkParcel.luau`, `ParkGround.luau`)**:
   - Expanded `castleZone` to `17.4 × 15.4m` (`lx 18.3..35.7, lz 13.4..28.8`, `min_inset >= 5.0m`, zero zone/tree/lamp/mound overlaps).
   - Upgraded 3-tower `ClimbingCastle`: `HighTower` `3.8 × 3.8m` (deck `4.6m`, turret spire `9.5m`), `UpperMidTower` `3.1 × 3.1m` (deck `3.5m`, spire `7.6m`), `MidTower` `3.1 × 3.1m` (deck `2.4m`, spire `6.3m`), wider `1.40m` stairs (`0.24m` rise), flanking deck safety rails beside slide mouths, smoother `31°` suspension bridges, seatable clubhouse nook `Seat`, welded crenellated battlements, spire roofs, handrails, rope net, and tube slide shells (`UnionAsync`) keeping part count leaner than before.

---

## 7. `D3` Forest & Park Bare Ground + Full-Map Empty-Space Scan & Fill

### Full-Map Programmatic Scan Summary
- Scanned the entire playable barrier interior (`DistrictBounds`, `x -256..532, z -258..346`, `441,071 m²`) at 1 m resolution against all 475 buildings (`VWorldBlocks` raw + `BuildingPlacement` + `quarterTurn`, `Blocks`, `MissingBarrierBlocks`), 12 `Streets`, `StreetsJeongha`, 317 `RoadNetwork` segments, all `Data/Sites/*.luau` (apartment complexes + `EdgeParcels`), `JeonghaParkPlayground`, `Park_254_2`, `Park_320_1`, `Zones.luau`, Round 1–2 landmarks (`SouthJunctionStreet`, `SouthRoadEastStreet`, `Gangnam1WestStreet`, `SchoolCampus`, `WelfareCentre`), and all 118 pre-existing D2 `VacantLots`.
- **Naver Road View 2026-04 panos inspected (saved ONLY to `$env:TEMP`, none committed)**:
  - West/West-South parks (`258-1공`, `산91임`, `산86임`): `nza5O9rWfBq0WqBv4Jvttg:265`, `O2e7XnAvTuF1iCJWkaWipg:270`
  - South `정하로` retaining wall, `산85-3임`/`산83임`/`산80-2임`/`산77-5임` wooded slopes & `637-35공` linear pine park: `nFUuGTEXghg01llz8hrDwA:355/:175`, `dnJEpXWy1dZF7St_gxw85A:175`, `zFGNavk5kN1BUlZgcviHhw:175`, `TlXKWwD5ptNkE4IDqKJ-EQ:175/:355`, `zCMYSaBVpJMA-n3L3pUUeQ:175/:355`
  - `Park_320_1` south/west verge & `강남11길`: `UPncLXyuHsRZA0V5ZCD08g:175`, `NoogduR8NduhJIghvLmlQg:355`
  - East `775-10공` (`충효로`) & NW hillside (`산102-1임`/`240-3공`/`326-1전`): `yRdp9SrBwb1M9XQGzTmbjw:175`, `imuH4ZQT8l5iAq6xBzgjHw:355/:270`

### Two-Tier Implementation Contract
1. **Tier 1 — Extended `VacantLots` (`data/observations/vacant_lots.json`, `src/shared/Data/VacantLots.luau`, `src/shared/Build/Kits/VacantLots.luau`)**:
   - Preserved all 118 D2 lots verbatim and added **85 newly scanned, QA-clean non-road empty lots** (`9,904.0 m²` newly covered; **203 total lots**, `22,445.0 m²`, 67 road-view verified; `297-1대` is already built by `SchoolWestStreet.luau` and excluded).
   - Added 3 lean, zero-sphere-shrub builders in `Kits/VacantLots.luau`:
     - `forest_floor_grove` (23 lots, `2,718 m²`): May `LeafyGrass` forest floor, pine-needle `Ground` bed, 1–2 granite boulders, welded wild grass/reed tufts, 1–3 1-part PBR `MeshTemplates` trees.
     - `park_verge_garden` (35 lots, `4,659 m²`): May `Grass` lawn, moss/clover bed, granite curb, landscape boulder, welded grass tufts, 1–3 `MeshTemplates` trees, plus wooden bench + flat stepping stones on wide linear-park segments (`>= 135 m²`, e.g., `637-35공` & Everville 3 / Dream Park greenway).
     - `gravel_pocket_lot` (2 lots, `272 m²`): compacted gravel pad, curb, wheel stops, 1 uploaded 3D mesh car, welded weeds.
     - Plus `open_gravel_pad` (+6 lots, `530 m²`) and `shophouse_yard` (+19 lots, `1,725 m²`).
2. **Tier 2 — NEW `src/shared/Build/Landmarks/ForestAndParkFill.luau` (`STREETS` landmark hook)**:
   - Contract: `--!strict`, idempotent, returns `function(district: Instance): number` (`> 0`), `MAX_PARTS = 1100` (actual ~620–660 parts), all BaseParts carry `Role` & `CanTouch = false`, thin moss/pine-needle beds carry `CanCollide = false` & `CastShadow = false` (preserving fixed 0.45 m walker step), ZERO sphere/ball shrubs (3 `Dress.weld` organic prototypes: `ForestFernClump`, `ParkCloverTuft`, `ForestBrushCluster`), 1-part PBR `MeshTemplates` trees, downward `probeSurface` raycast (`y = 1.95 m -> -0.40 m`) plus 5-point `probeFlatBed` (center + 4 rotated corners inside bounds, non-forbidden, `|cornerY - centerY| <= 0.08 m`) rejecting roads, sidewalks, buildings, EPDM, sand, `PathSeg`/`PathJoint`/`BrickEntry`/`CheekWall`, `EdgeRetaining`, hedges, trees, and play equipment.
   - **Section A**: `JeonghaParkPlayground` (`ParkParcel`) bare lawn pockets (8 4-corner-verified beds `inset >= 1.90 m`, 7 boulders, 16 welded tufts, 3 shade trees — 0 overlap with fence/hedge/EPDM/mounds/paths/lamps/trees/`Gangnam1WestStreet`).
   - **Section B**: `Park_320_1` (`강남3공원`, specifically fixing bare south/east verge `x~445, z~195` flagged in `#68`) & `Park_254_2` (`강남1공원`, strictly honoring `강남4길 13` exclusion via `NeighborhoodParks.containsPoint`) — 15 4-corner-verified flat beds (`inset >= 0.85 m`, `ΔY <= 0.08 m`), 12 boulders, 28 welded foliage clusters, 7 shade trees.
   - **Section C**: **22 continuous-SAT-verified 0-overlap rotated/diagonal bare wedges** (`2,090.2 m²`, `0.000 m` overlap and `>= 0.15 m` clear of all `EdgeParcels`, buildings, roads, sites, parks, and 203 `VacantLots`) across Central-South greenway (`x~94..108, z~166..187` joining `JeonghaParkPlayground` to Everville 3 / Dream Park), West Park `e4`, West-South Park, NW Hillside `e5`/`e6`, and South `정하로` / `637-35공`.
   - **Section D**: Enriches all **28 sparse forest/park/terrace `EdgeParcels`** (`>26,000 m²`, previously only 1–2 trees each) with exact single-tier band placement + 5-point `probeFlatBed` moss/pine-needle beds, granite boulders, welded fern/clover/brush clusters, ~120+ 1-part PBR `MeshTemplates` pines/deciduous trees, and 1:1 replacement of `EdgeLand`'s spherical `EdgeHedge` parts with welded organic `ForestBrushCluster` (net +0 parts).
   - **Exact 1-line wiring for `@integrator` in `src/shared/Build/Landmarks/init.luau` (inside `STREETS`)**:
     `require(script.ForestAndParkFill),`

### Part Budget & Threat Check
- Tier 1 (`VacantLots` +85 lots): ~+631 parts (`PART_BUDGET = 11500 <= 12000`; `qa/test_life_vacant_lots.py` worst-case estimate `2832 <= 12000`).
- Tier 2 (`ForestAndParkFill.luau`): ~+645 parts (`MAX_PARTS = 1100`).
- Combined net D3 addition: **~+1,276 parts** (well under `+3,000` budget; total world `baseParts ~132,961 << 175,000`).
- Zero phone numbers, faces, logos, `.CollisionFidelity` property writes, sphere shrubs, or unapproved file edits.

---

## 8. `F3` Real Small Plant Meshes — Zero Sphere/Ball Shrubs Map-Wide

### Architecture (`MeshTemplates.luau`, `TreeBuilder.luau`, `scripts/studio/tree_templates.luau`)
- **9 real 1-part PBR foliage templates** (`Shrub_Boxwood`, `Shrub_Boxwood__2`, `Shrub_Hedge`, `Shrub_Hedge__2`, `Shrub_Azalea`, `Shrub_PineDwarf`, `Shrub_PotPlant`, `Shrub_PotPlant__2`, `Shrub_Fern`) derived directly from the verified Creator Store PBR alpha-cutout `Leaves` `MeshPart`s (`8205214267`, `98950444096614`, documented in `docs/asset-sources.md`, zero scripts).
- `MeshTemplates.ensurePlantTemplates()` automatically derives any missing `Shrub_*` templates from `ReplicatedStorage.MeshTemplates.Tree_*` at build time (no manual Studio re-import needed, while respecting any pre-baked or future Creator Store `Shrub_*` templates via `scripts/studio/tree_templates.luau`).
- `MeshTemplates.placeShrub(parent, opts)` fits each single `MeshPart` to exact `(sizeM.X, sizeM.Y, sizeM.Z)` world dimensions (stripping any baked Y yaw via `stripBakedYaw` and sizing orthogonally for 90°/180°/tilted FBX rotations), sinks `2–4 cm` cleanly into soil/pot rims, computes luminous `SurfaceAppearance.Color` tint multipliers (`shrubTint`) preserving May greens, pink azalea (`철쭉`), yellow-green forsythia, and golden weeds, sets `Role` / `RealPlant` / `ShrubKind` / `CanTouch = false`, and falls back offline to a 1-part welded multi-blade leaf cluster (zero `SpecialMesh.Sphere` / `PartType.Ball`).
- `TreeBuilder.placeShrub(ctx, parent, posM, sizeM, opts)` provides a 1-call `Streetscape`/`Nature`/`ApartmentSite` helper (and offline `TreeBuilder` canopy fallback now uses angled multi-plane leaf slabs instead of `SpecialMesh.Sphere`).

### Map-Wide 1,260 -> 0 Sphere/Ball Shrub Elimination
1. **Direct source replacements (owned F3 files)**:
   - `AlleyMicroDetails.luau` (`346` `PlantFoliage` balls + `StyrofoamGreens` boxes) -> `MeshTemplates.placeShrub` (`pot_plant` / `fern`, +0 parts).
   - `Dress.luau` (`~165` `LeafyGrass` `SpecialMesh.Sphere` shrubs + `Grass` `*Shrub*/*Plant*` boxes across all Landmarks) -> `MeshTemplates.placeShrub` with unparented compat dummy `Part` return (100% compatible with `DreamParkGate.luau:289` `leaf.Shape` and `Gangnam6.luau:502` `shrub.CastShadow`, +0 parts).
   - `SchoolLandscaping.luau` (`56` `SchoolHedgeFoliage` spheres + `56` `SchoolHedgeCore` boxes) -> `TreeBuilder.placeShrub` (`hedge`, **-56 parts**).
   - `Streetscape/Props.luau` (`~53` `PotPlant` balls + `FoamBox` boxes) -> `MeshTemplates.placeShrub` (`pot_plant` / `fern`, +0 parts).
   - `ParkGround.luau` (rectangular blocky `ParkHedge_*` slabs) -> segmented 1-part PBR `Shrub_Hedge` runs (`~2.8 m` spans, `~+40` parts).
   - `ForestAndParkFill.luau`: upgrades `ForestBrushCluster` placements to real 1-part PBR shrubs AND runs a district-wide `isLegacySphereShrub` + `MeshTemplates.replaceSphereShrub` 1:1 sweeper (net `+0` parts) catching all remaining unowned legacy spheres (`SiteHedge` 640, `EdgeHedge` ~55, `SlopeShrub` 24, `CornerHedge` 4, `WallShrub` 21, `Weeds` 46) while strictly sparing non-plant spheres (lamp globes, stone bollards, trash bags, jars, pavilion finials, tower domes, pansy dots).
2. **Optional 1-block source wiring for `@integrator` in `src/shared/Build/Kits/ApartmentSite.luau:689` (`SiteHedge`, 640 balls)**:
   Replace lines 689–712 (`local p = Util.part(... "SiteHedge" ...) ... SpecialMesh.Sphere`) with `TreeBuilder.placeShrub(ctx, parent, Vector3.new(wp.X, 0.18, wp.Z), if longZ then Vector3.new(math.min(w * 0.62, 1.35), 0.78 + rng:NextNumber() * 0.18, step * 1.04) else Vector3.new(step * 1.04, 0.78 + rng:NextNumber() * 0.18, math.min(d * 0.62, 1.35)), { kind = "hedge", yawRad = math.rad(bed.yawDeg or 0), color = Util.lerpColor(if i % 2 == 0 then hc.mid else hc.shade, 0.08, rng), role = "SiteHedge", name = "SiteHedge", collide = true, shadow = true })`.
3. **Part budget impact**: **Net `~-16` parts** across the whole map (`SchoolLandscaping -56`, `ParkGround ~+40`, all other 1,200+ replacements `+0` net) — `baseParts` stays ~`127,869 << 175,000` with 60 fps instanced `MeshPart` rendering.
