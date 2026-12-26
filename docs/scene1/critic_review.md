# Scene 1 Visual & Quality Critic Review (`critic_review.md`)

- **Role:** Independent Visual & Quality Critic (built no code; read-only on `src/` and `scripts/`)
- **Target Standard:** `ORDER.yaml` (`owner_review_1`, `owner_decision`, `quality`) & `docs/STANDING_ORDERS.md` Rule 12 — *"A stranger shown the capture should take it for a photograph of a Korean street at first glance. Name what gives it away as Roblox and remove that first."*
- **Ground-Truth References Inspected:**
  - `data/observations/roadview_2026-12-16_pass1.md`
  - `data/observations/roadview_2026-12-16_pass1_shots/`: `01_start_lane.webp`, `03_lane_shopfronts_east.webp`, `04_gangnam1gil_north.webp`, `05_junction_north_end.webp`, `14_school_building_south.jpg`, `15_school_gate_south.jpg`, `16_school_gate_shop.jpg`, `17_school_SE_corner_junction.jpg`, `18_school_east_gate_daycare.jpg`, `19_east_side_shops.jpg`, `20_gangnam1gil_south_junction.jpg`, `21_gangnam1gil_shop_taekwondo.jpg`
  - `docs/scene1/views.json` (`realPlace` descriptions for `v01`–`v08`)

---

## PASS 1 — Pre-Facade/Signs/Street Baseline (`baseline` → `life` → `nature`)

### Captures Inspected (Pass 1)
- **Baseline** (`5433629`, `137,126` BaseParts, `587` MeshParts): `data/captures/scene1/baseline/v01..v08_{day,night}.png`
- **Life** (`3e17dab`, `136,569` BaseParts, `586` MeshParts): `data/captures/scene1/life/v01..v08_{day,night}.png` + `data/captures/scene1/director/light_3e17dab.png`
- **Nature (Latest Scored State)** (`31d4a5f`, `147,002` BaseParts, `53` MeshParts): `data/captures/scene1/nature/v01..v08_{day,night}.png`

### 1. Owner Hard-Gate Verification: Outside Mountains, Void, Barrier Gaps
| Check | Baseline (`5433629`) | Latest (`nature 31d4a5f`) | Verdict |
|---|---|---|---|
| Outside mountains (`BackdropHills`) removed | **FAIL** — large grey mountain wedges visible in `v02`, `v03`, `v05`, `v06`, `v07`, `v08` (`backdrop=193`) | **PASS** — `backdrop=0`; zero mountains visible in any of the 8 views | **PASS** |
| No void visible | **PASS** | **PASS** — zero skybox void leaks at horizon | **PASS** |
| No perimeter barrier gaps | N/A | **PASS** — continuous 82m enclosure (`barrier=439`), zero gaps | **PASS** |
| **Stranger-test visual caveat on barrier** | N/A | **FLAG (< 4)** — 82m barrier reads as a gigantic flat pale-cyan/grey box room with razor-sharp straight top edge & visible 90° wall corner (`v03_day`, `v05_day`, `v06_day` left & center, `v08_day`), and glows as a bright navy-blue rectangular slab against the pitch-black starry sky at night (`v01_night`, `v03_night`, `v05_night`, `v06_night`, `v08_night`). | **NEEDS VISUAL POLISH** |

---

### 2. Pass 1 Scorecard (Scored on Latest `nature/31d4a5f` Captures, 1–5 Scale)

> **Rule (`ORDER.yaml` quality):** Every score `< 4` requires another pass and is flagged with **`[!]`**.
> **Dimensions:** `S&P` = Shape & proportion · `C&M` = Colour & material · `Lgt` = Light · `D2m` = Detail at 2 m · `D30m` = Detail at 30 m · `Clean` = Nothing repeated, floating, or overlapping.

| View | Mode | Capture Path | S&P | C&M | Lgt | D2m | D30m | Clean | Avg | Status |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---|
| **v01_gate_school** | Day | `data/captures/scene1/nature/v01_gate_school_day.png` | 2 [!] | 2 [!] | 3 [!] | 2 [!] | 2 [!] | 2 [!] | **2.2** | **REDO** |
| **v01_gate_school** | Night | `data/captures/scene1/nature/v01_gate_school_night.png` | 2 [!] | 2 [!] | 1 [!] | 2 [!] | 1 [!] | 2 [!] | **1.7** | **REDO** |
| **v02_gate_shops_east** | Day | `data/captures/scene1/nature/v02_gate_shops_east_day.png` | 2 [!] | 2 [!] | 3 [!] | 2 [!] | 2 [!] | 2 [!] | **2.2** | **REDO** |
| **v02_gate_shops_east** | Night | `data/captures/scene1/nature/v02_gate_shops_east_night.png` | 2 [!] | 2 [!] | 2 [!] | 2 [!] | 2 [!] | 2 [!] | **2.0** | **REDO** |
| **v03_gangnam1_north** | Day | `data/captures/scene1/nature/v03_gangnam1_north_day.png` | 2 [!] | 2 [!] | 3 [!] | 2 [!] | 2 [!] | 3 [!] | **2.3** | **REDO** |
| **v03_gangnam1_north** | Night | `data/captures/scene1/nature/v03_gangnam1_north_night.png` | 2 [!] | 2 [!] | 1 [!] | 1 [!] | 1 [!] | 3 [!] | **1.7** | **REDO** |
| **v04_gangnam1_south** | Day | `data/captures/scene1/nature/v04_gangnam1_south_day.png` | 2 [!] | 2 [!] | 3 [!] | 2 [!] | 2 [!] | 2 [!] | **2.2** | **REDO** |
| **v04_gangnam1_south** | Night | `data/captures/scene1/nature/v04_gangnam1_south_night.png` | 2 [!] | 2 [!] | 1 [!] | 1 [!] | 1 [!] | 2 [!] | **1.5** | **REDO** |
| **v05_gil6_junction** | Day | `data/captures/scene1/nature/v05_gil6_junction_day.png` | 2 [!] | 2 [!] | 3 [!] | 2 [!] | 2 [!] | 2 [!] | **2.2** | **REDO** |
| **v05_gil6_junction** | Night | `data/captures/scene1/nature/v05_gil6_junction_night.png` | 2 [!] | 2 [!] | 1 [!] | 1 [!] | 1 [!] | 2 [!] | **1.5** | **REDO** |
| **v06_north_junction_gangnam5** | Day | `data/captures/scene1/nature/v06_north_junction_gangnam5_day.png` | 2 [!] | 1 [!] | 2 [!] | 2 [!] | 1 [!] | 2 [!] | **1.7** | **REDO** |
| **v06_north_junction_gangnam5** | Night | `data/captures/scene1/nature/v06_north_junction_gangnam5_night.png` | 2 [!] | 1 [!] | 1 [!] | 1 [!] | 1 [!] | 2 [!] | **1.3** | **REDO** |
| **v07_school_south_corner** | Day | `data/captures/scene1/nature/v07_school_south_corner_day.png` | 2 [!] | 2 [!] | 3 [!] | 2 [!] | 2 [!] | 2 [!] | **2.2** | **REDO** |
| **v07_school_south_corner** | Night | `data/captures/scene1/nature/v07_school_south_corner_night.png` | 2 [!] | 2 [!] | 2 [!] | 2 [!] | 2 [!] | 2 [!] | **2.0** | **REDO** |
| **v08_south_commercial** | Day | `data/captures/scene1/nature/v08_south_commercial_day.png` | 2 [!] | 2 [!] | 2 [!] | 2 [!] | 2 [!] | 2 [!] | **2.0** | **REDO** |
| **v08_south_commercial** | Night | `data/captures/scene1/nature/v08_south_commercial_night.png` | 2 [!] | 2 [!] | 1 [!] | 1 [!] | 1 [!] | 2 [!] | **1.5** | **REDO** |

- **Pass 1 Overall Averages:** Day **2.1 / 5.0** · Night **1.6 / 5.0** · Combined **1.9 / 5.0**
- **Scores ≥ 4:** `0 / 96` (100% of dimensions across all 8 views day & night are `< 4` and require improvement).

---

### 3. Stranger Test — What Gives Each Capture Away as Roblox FIRST

1. **`v01_gate_school`**: Floating diagonal black bar over two grey pillars + floating black box atop the left gate pier; green half-dome/stick prop sitting on the concrete sidewalk outside the gate; flat dark-blue opaque school windows; cartoon bonsai-ball pine; neon-yellow double highway line on charcoal asphalt; at night pitch-black road with glowing cyan-blue apartment towers and barrier slab.
2. **`v02_gate_shops_east`**: Bare concrete utility pole with empty crossbars (zero wires!) slicing directly across `Mellow Black COFFEE` and `눈높이 예스클래스`; door frames clipping straight into sign lettering (`Lucy's Englishbuddy`, `Mellow Black COFFEE`); untextured solid grey placeholder cube on left sidewalk; floating dark-grey prism in upper-right frame; flat-roof box where 강남1길 77 should have a red shingle pitched gable roof + wooden deck; zero parked cars; unlit shopfronts at night.
3. **`v03_gangnam1_north`**: Deserted pitch-black highway with thick neon-yellow double center lines (real 강남1길 is narrow, pale-grey/red-zone, packed with parked sedans on both curbs); zero overhead cables; cartoon stacked-blob pine & leaf-plate trees; gigantic flat sky-blue rectangular barrier wall cutting straight across the horizon (and glowing bright navy at night).
4. **`v04_gangnam1_south`**: Same sterile deserted black road with zero parked cars and zero overhead wires; four identical cartoon lollipop trees lined up along the school fence; monolithic identical blue-striped apartment towers behind; pitch-black unlit night corridor.
5. **`v05_gil6_junction`**: **Green weeds sprouting straight out of the middle of the white zebra crosswalk** (both day & night!); huge untextured grey placeholder cube blocking the foreground sidewalk corner; abrupt broken sidewalk transition to a bare grey wedge; blue `지앤미 에스테틱` fascia overlapping 2F windows; stark-white crosswalk on black asphalt instead of yellow zebra on red school-zone pavement; zero cars/wires; pitch-black night alley ending in a glowing navy barrier rectangle.
6. **`v06_north_junction_gangnam5`**: **Blinding flat untextured baby-pink plastic road slab** (`강남5길` school zone) beside pitch-black untextured asphalt; razor-sharp 90° corner and straight top edge of the 82m barrier wall unmistakably enclosing the world like a giant soundstage; lone cartoon tree at the vanishing point; yellow tactile strip leading into empty black asphalt with no crosswalk; zero signals/cars/wires; pitch-black 4-lane arterial at night.
7. **`v07_school_south_corner`**: Smooth flat red plastic school-zone slab with a raised untextured dark-grey manhole plate and a black seam crack along the curb; lumpy dark-green bushes sitting directly on bare untextured grey concrete sidewalk with no planter/soil bed; blank grey concrete bunker box with blue painted rectangles instead of the stepped red-brick school wing + round yellow-framed porthole stair tower; identical blue-striped apartment towers.
8. **`v08_south_commercial`**: Mirror-image grey boxes for `bhc CHICKEN` and `7-ELEVEN` with stark-white blank sign boards, plain black sans-serif text, opaque flat-blue glass, and zero awnings/interiors; **a green weed tuft sticking out of the middle of the black asphalt carriageway**; zero parked cars/wires; at night `7-ELEVEN` and `bhc CHICKEN` are pitch-dark unlit dead shells while 2F windows glow like blinding flat white/yellow Neon blocks.

---

### 4. Top 3 Weakest Points Per Lane & Actionable Feedback

#### Lane `nature` (Already integrated at `31d4a5f` — **regression flagged**)
1. **`WallWeeds` spawning on active roadway & zebra crosswalks:** Green grass tufts protrude straight out of the white zebra crosswalk in `v05_gil6_junction_{day,night}.png` and out of the middle of the black asphalt road in `v08_south_commercial_day.png` (plus sidewalk edge scatter in `v02`). **Fix:** Exclude all `RoadNetwork`, `Streets` asphalt, crosswalk stripes, and middle-of-sidewalk surfaces from `WallWeeds`; anchor strictly to building foundation wall-to-ground joints (`<= 0.15 m` from wall face).
2. **`SchoolLandscaping` hedges sitting on bare concrete & cartoon fallback trees (+10,433 parts, MeshParts 586 → 53):** In `v07_day`, lumpy dark-green bush blobs sit directly on raw grey sidewalk with no planter curb/soil; in `v01`/`v03`/`v04`/`v06`/`v07`, schoolyard and street trees still read as chunky cartoon balls/plates (and replacing 533 `MeshTemplates` trees with procedural fallbacks bloated `streetscape` by `+10,433` BaseParts). **Fix:** Keep/restore slender early-spring leafless deciduous silhouettes + organic Korean red pines (`Pinus densiflora`), wrap hedges in granite planter curbs + soil mulch beds, and audit part budget before Blender uploads unblock.
3. **82m `PerimeterBarrier` reads as a sharp-edged indoor box wall:** While it passes the hard gate (0 mountains, 0 void, 0 gaps), its razor-sharp horizontal rim and visible 90° corner (`v06_day` left & center, `v03`, `v05`, `v08`) plus bright navy-blue night glow (`v01_night`, `v03_night`, `v05_night`, `v08_night`) instantly betray Roblox. **Fix:** Coordinate with `life` so night `Atmosphere.Color`/`Decay` doesn't illuminate the far barrier brighter than the black sky, and soften/feather the upper barrier silhouette or sky-blend material so 90° corners don't cut across street corridors.

#### Lane `life` (Integrated at `3e17dab`)
1. **Night lighting is pitch-black across 6 of 8 views (`v01`, `v03`, `v04`, `v05`, `v06`, `v08` = 1/5):** Streetlamps either lack active light emitters or have tiny range/brightness (only 1 lamp pool visible in `v02`, `v04`, `v07`), leaving major streets (`강남1길`, `강남5길`, `강남6길`) pitch black while `Atmosphere` makes distant apartments (`v01_night`) and the 82m barrier glow unnatural cyan/navy against a black starry sky. **Fix:** Tune night `Lighting` preset (`OutdoorAmbient`, `ExposureCompensation`, `Atmosphere.Color`/`Decay`/`Density` at 22:00) AND ensure streetlamps cast warm sodium/LED pools along 강남1길/강남5길/SchoolSouth; eliminate blinding uniform Neon upper windows in favor of varied warm-dim curtains/interiors.
2. **Zero parked Korean cars visible in ANY of the 8 Scene 1 views:** Real 강남1길 (`01_start_lane`, `04_gangnam1gil_north`, `19_east_side_shops`, `21_gangnam1gil_shop_taekwondo`) is defined by parallel-parked sedans/SUVs/Porter trucks along both curbs. All 8 Studio views look like an evacuated ghost town. **Fix:** Populate curb-side parallel parked vehicles along Scene 1 streets (avoiding crosswalks/gate/hard gates) and verify `Car_Sedan`/`Car_SUV`/`Car_Porter` placement inside `x 60..175, z -110..110`.
3. **Playtest memory jump (+1.82 GB) & persistent console errors:** `round_metrics.json` shows `clientTotalMemoryMb` jumped `6235.4 → 8055.1 MB` between `baseline` and `life`, with 3 recurring playtest console errors (`hud` Rect.Top, `inventory bar` Rect.Bottom, `MaterialLibrary.ensure` BaseMaterial capability).

#### Lane `facade` (Pre-merge baseline critique — to be re-scored in Pass 2 after `facade/` captures)
1. **Opaque flat-blue windows & identical grey concrete boxes:** Every shopfront (`v02`, `v05`, `v06`, `v08`) has flat uniform blue opaque panes with zero interior depth/curtains/shelving, and verified buildings (`강남1길 77` red shingle pitched gable + wooden deck, `강남1길 75` beige stone + piloti, `강남1길 81` charcoal slate) collapse into generic grey boxes.
2. **School main gate & SE corner mismatch (`v01`, `v07`):** Floating black bar/box over `v01` gate piers, grey concrete piers instead of red-brown brick piers, missing iconic beige entrance portal canopy (`안동강남초등학교` / `병설유치원`) and grey guard annex; `v07` shows a blank grey concrete bunker instead of the 3–4F red-brick wing with crisp white concrete floor bands, white sliding mullions, and stacked yellow-framed round porthole stair windows (`14`/`16`/`17`/`18`).
3. **Identical blue-striped apartment towers (`v01`, `v04`, `v07`):** Background apartments read as monolithic dark blue-grey striped slabs (explicitly flagged in `owner_review_1`), whereas real Jeongha-dong apartments (`14`–`18`, `20`) are crisp off-white/light-grey with pale pink/salmon accent bands and recessed white PVC balcony grids.

#### Lane `signs` (Pre-merge baseline critique — to be re-scored in Pass 2 after `signs/` captures)
1. **Dead unlit signs at night & generic flat white boards by day (`v02`, `v08`):** `7-ELEVEN` and `bhc CHICKEN` (`v08`) are stark-white flat rectangles with default black sans-serif text (missing 7-Eleven's signature green/orange/red fascia + lit glass interior and bhc's brown awning); at night, ground-floor signs (`Lucy's Englishbuddy`, `Mellow Black COFFEE`, `DAICLO`, `7-ELEVEN`, `bhc CHICKEN`) are dark/unlit instead of glowing Korean LED fascia/channel signs.
2. **Sign-to-architecture clipping & overlap (`v02`, `v05`, `v06`):** Door frames clip directly into `Lucy's Englishbuddy` and `Mellow Black COFFEE` lettering (`v02`); blue `지앤미 에스테틱` fascia overlaps the top half of 2F windows (`v05`); `권민성수학` white awning clips the storefront (`v06`); school gate yellow sign text is cramped/overlapping (`v01`).
3. **Missing verified shopfront identity (`v02`, `v05`, `v06`):** `강남1길 83` (`강남피아노클래스` + yellow-grey striped awning) is blank in `v02`; real-world window decals, hanging vertical academy signs, and menu/poster boards (`03`/`04`/`19`/`21`) are absent.

#### Lane `street` (Pre-merge baseline critique — to be re-scored in Pass 2 after `street/` captures)
1. **Unrealistic asphalt & neon/pastel road surfaces (`v01`–`v08`):** Carriageway asphalt is near-black charcoal (real asphalt in `01`/`04`/`19` is weathered pale blue-grey) with thick neon-yellow double center lines that don't exist on narrow 강남1길; `강남5길` school-zone (`v06`) is a blinding flat baby-pink plastic slab (`1/5`); `v07` school-zone is smooth flat red plastic with a raised untextured manhole rectangle and curb seam crack.
2. **Zero overhead power/telecom wires & floating/placeholder street clutter:** Concrete utility poles in `v02`, `v03`, `v04` have empty crossarms with **zero sagging overhead cables** (one of the most defining silhouettes of Korean neighborhood streets in every single reference photo `01`–`21`!). Untextured solid grey placeholder cubes sit prominently on sidewalks in `v02`, `v04`, `v05`, `v06`; floating grey beam intrudes top-right of `v02`; utility pole in `v02` blocks `Mellow Black COFFEE` sign.
3. **Crosswalk, school-zone & sidewalk polish (`v05`, `v06`, `v07`):** `v05` has white zebra stripes on black asphalt instead of yellow zebra on red school-zone pavement (and broken sidewalk cutoff on left); `v06` has a yellow tactile strip leading into black asphalt with NO crosswalk and NO traffic signals; all views lack white painted `'강남1길'` / `'30'` / `'어린이보호구역'` pavement markings, orange traffic cones, yellow triangle corner bollards (`17`), and green-wrapped school-zone poles.

---

### 5. Cross-Check Notes on Current Metrics (for `@integrator`, `@optimizer`, `@auditor`)
Verified directly against `docs/scene1/round_metrics.json` and `docs/scene1/metrics.md`:
1. **Part & Mesh anomaly in Round 5 (`nature 31d4a5f`):** `baseParts` jumped `+10,433` (`136,569 → 147,002`, `descendants 162,474 → 177,539`) while `meshParts` dropped `586 → 53` (`-533` MeshParts). Still inside the `120k–180k` Rule 12 budget, but `+10.4k` procedural fallback parts for trees that still look cartoonish is a poor cost/quality trade-off.
2. **Memory & Console Error baseline (`baseline 5433629` vs `life 3e17dab`):** `clientTotalMemoryMb` rose `6235.4 → 8055.1 MB` (`BaseParts` tag `677.2 → 907.0 MB`), while `fpsP50` stayed ~60.1–60.2 at gate (`109.7, 1.4, 3.9`; densest complex `-44.6, 1.4, -22.0` not yet measured). Three playtest console errors remain unresolved (`hud` Rect.Top, `inventory bar` Rect.Bottom, `MaterialLibrary.ensure` BaseMaterial Plugin capability).
3. **Audit & Optimization cross-check pending:** Will independently verify `@optimizer`'s Before/After FPS & memory numbers (confirming zero concurrent Blender/rebuild runs) and `@auditor`'s findings & test proofs against actual outputs once posted.

---

## PASS 2 — Post-Facade / Signs / Street & Optimization Review
*(Pending `@integrator` completion of `facade/`, `signs/`, and `street/` captures and `@optimizer` / `@auditor` posts.)*
