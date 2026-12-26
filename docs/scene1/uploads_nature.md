# Scene 1 — Nature Blender Meshes & Upload Ledger

- **Lane:** `nature` (`scene1/nature`)
- **Blender Version:** Blender 5.2.6 LTS (`%LOCALAPPDATA%/Programs/Blender/blender.exe`)
- **Generator Script:** `assets/blender/nature/build_nature_meshes.py`
- **Source Scene:** `assets/blender/nature/nature_assets.blend`
- **Preview Render:** `assets/blender/nature/renders/species_grid.png`
- **Stated Season:** `2026-05-w1` (first week of May, clear weather — director decision in `verdict_nature_2`; replaces `2026-03` early-spring label)
- **Upload Status:** `pending_owner_upload_dir` — Studio MCP `get_permissions` confirms `open-cloud:asset:write = true` and `open-cloud:asset:read = true`, but `upload_directories` is currently empty (`[]`). Per `ORDER.yaml` (no permission changes by workers), adding `assets/blender/nature` to Studio Assistant Local File Access is logged under `needs_owner` in `REPORT.yaml`. Once enabled, each GLB and Graffiti PNG below should be uploaded **once** as a private asset (free).

## Asset Table (18 GLB Meshes)

| Template Name (v2) | File | Tris (Trunk / Canopy / Total) | Height × Width (m) | Asset ID | SHA-256 |
|---|---|---:|---:|---|---|
| `Tree_Ginkgo_Young_v2` | `assets/blender/nature/glb/tree_ginkgo_young.glb` | 476 / 896 / 1372 | 6.31 × 3.35 | `pending` | `18f071f6e31009e10dea00d8d4183179f334e250777db3c8b1804b16409b57c8` |
| `Tree_Ginkgo_Mid_v2` | `assets/blender/nature/glb/tree_ginkgo_mid.glb` | 476 / 1536 / 2012 | 8.43 × 4.26 | `pending` | `03e0237bfbeadd5caaf25e27d8a592edb673c9232d56fadb670828c44e0a5628` |
| `Tree_Ginkgo_Mature_v2` | `assets/blender/nature/glb/tree_ginkgo_mature.glb` | 476 / 2240 / 2716 | 10.08 × 4.82 | `pending` | `0f550f3f83580b6091db01784ad4aa8fab4367cc3f0fcdf7a3320a8c3acfe95b` |
| `Tree_Maple_Young_v2` | `assets/blender/nature/glb/tree_maple_young.glb` | 410 / 896 / 1306 | 4.56 × 4.05 | `pending` | `c970c5c63de8ac795e3943b1a00dad9111be10da106c670df27af491050251c5` |
| `Tree_Maple_Mid_v2` | `assets/blender/nature/glb/tree_maple_mid.glb` | 410 / 1536 / 1946 | 6.07 × 5.69 | `pending` | `bf370c36c735b9c7c5198b07a1194c9760b1bf76c70f70a05bab5575235fbc06` |
| `Tree_Maple_Mature_v2` | `assets/blender/nature/glb/tree_maple_mature.glb` | 410 / 2240 / 2650 | 7.25 × 7.20 | `pending` | `4ad580d170ac18ca558e31d4fd1248ea0185198b6ba29e08706134f55d7fb75f` |
| `Tree_Cherry_Young_v2` | `assets/blender/nature/glb/tree_cherry_young.glb` | 410 / 896 / 1306 | 4.61 × 4.61 | `pending` | `a7c68774c17e3b4cb43906941aaf71a4a72d2daf9ee92bf92c7556ef877e3bf6` |
| `Tree_Cherry_Mid_v2` | `assets/blender/nature/glb/tree_cherry_mid.glb` | 410 / 1536 / 1946 | 6.26 × 6.82 | `pending` | `f9dd956e4fe4bd921268200ca1cea19c5033dea1fcd93a3635d89f3d25fe96f1` |
| `Tree_Cherry_Mature_v2` | `assets/blender/nature/glb/tree_cherry_mature.glb` | 410 / 2240 / 2650 | 7.33 × 7.71 | `pending` | `b12e95abaef03083c69e0c1e7fe1aa1dc42ba749a1bad69687813739e5847781` |
| `Tree_Zelkova_Young_v2` | `assets/blender/nature/glb/tree_zelkova_young.glb` | 456 / 896 / 1352 | 5.27 × 4.74 | `pending` | `5992158c871a7d91467d85cf9ed13c0114d4cf4239aa209a2cbe35b24f285c95` |
| `Tree_Zelkova_Mid_v2` | `assets/blender/nature/glb/tree_zelkova_mid.glb` | 456 / 1536 / 1992 | 7.26 × 5.89 | `pending` | `afa40cebea0016cf42f2e6196fa1297bb0097f72d7b9eef7021755ff435d6275` |
| `Tree_Zelkova_Mature_v2` | `assets/blender/nature/glb/tree_zelkova_mature.glb` | 456 / 2240 / 2696 | 9.47 × 7.48 | `pending` | `059d0b61dd7d272b5433a75d5099b3623fac0e77b75bc8bac766ce5242e7d3c4` |
| `Tree_Pine_Young_v2` | `assets/blender/nature/glb/tree_pine_young.glb` | 476 / 896 / 1372 | 5.18 × 4.92 | `pending` | `a91eeec652a1eeb2b830e1b9e59dd111be840d6685cc9416405f77d6a51f13e1` |
| `Tree_Pine_Mid_v2` | `assets/blender/nature/glb/tree_pine_mid.glb` | 476 / 1536 / 2012 | 6.79 × 5.14 | `pending` | `56d246257665314d0def27d6d0a78ba1bdeaff12205b0c1bd8e7f45ca3315971` |
| `Tree_Pine_Mature_v2` | `assets/blender/nature/glb/tree_pine_mature.glb` | 476 / 2240 / 2716 | 8.52 × 6.91 | `pending` | `338bb7bf971a3b74dfb86f1c020a20827cc87c51e59d8b5ff06e889b81bb9671` |
| `Hedge_Boxwood_v2` | `assets/blender/nature/glb/hedge_boxwood_section.glb` | 0 / 348 / 348 | 1.31 × 3.19 | `pending` | `06ff08c991870475a03150b564f32f68a6522d12ca325327d12284c2620db965` |
| `Hedge_Cypress_v2` | `assets/blender/nature/glb/hedge_cypress_section.glb` | 0 / 348 / 348 | 1.94 × 3.16 | `pending` | `dc365f709d778c8b8eab74062da5696df89455872b2d2d7663b0c354fb65163a` |
| `Weed_Tuft_Spring_v2` | `assets/blender/nature/glb/weed_tuft_spring.glb` | 0 / 96 / 96 | 0.30 × 0.59 | `pending` | `7024418424eea320d560d528bb16edc1225e99e20419e48168ca54d643c50c2f` |

## Import Verification Notes (for lane `integ`)

- All textures are procedurally generated PNGs (no copyrighted or roadview-cropped images) embedded inside each `.glb`.
- Scale: authored in real meters (Y-up via glTF export). On import, verify height in studs = `height_m * 3.5714` per `rbx-import-asset` step 5c.
- Set `SurfaceAppearance.AlphaMode = Enum.AlphaMode.Transparency`, `MeshPart.Transparency = 0`, `MeshPart.DoubleSided = true` on `*_Canopy` / `Hedge_*` / `Weed_*` MeshParts so sunlight filters crisply through leaf cutouts with proper depth sorting.
- Tag imported canopy MeshParts with `CollectionService` tag `"WindCanopy"` (or let `TreeBuilder` apply it on clone) so `Nature/FoliageWind.luau` gently animates them.

## Graffiti Barrier Mural PNG Table (14 Original Andong/Jeongha-dong Murals, `1024×512`)

- **Generator Script:** `assets/blender/nature/graffiti/generate_graffiti_pngs.py`
- **Manifest:** `assets/blender/nature/graffiti/manifest.json`
- **Runtime Bridge:** `src/shared/Nature/GraffitiMurals.luau` renders vector `SurfaceGui` (`Path2D`, `UIGradient`, `UIStroke`, `NotoSansCJKFallback`) immediately while uploads are blocked, and automatically swaps in uploaded `Image` decals once Asset IDs are populated.

| Index | Mural ID | Theme (KR) | File | Resolution | Asset ID | SHA-256 |
|---:|---|---|---|---|---|---|
| 1 | `01_hahoe_mask` | 하회탈 | `assets/blender/nature/graffiti/png/01_hahoe_mask.png` | 1024×512 | `pending` | `8dd1572f757d8b5a250827a2c37ff9da7c1cad0e195c0dec00fd99f6a56e4fbf` |
| 2 | `02_nakdong_river` | 낙동강 물결 | `assets/blender/nature/graffiti/png/02_nakdong_river.png` | 1024×512 | `pending` | `16b198e1b5871c08d36f2c732a9b08bb119838e02510c2e55f4ace93bcf926fc` |
| 3 | `03_woryeonggyo_bridge` | 월영교 | `assets/blender/nature/graffiti/png/03_woryeonggyo_bridge.png` | 1024×512 | `pending` | `e26271da0e00c2b497f15782d42be36c7a93243ce85168bd9b0e3d6548399225` |
| 4 | `04_flying_cranes` | 안동 학 | `assets/blender/nature/graffiti/png/04_flying_cranes.png` | 1024×512 | `pending` | `0d9327b0163f293dd6c9e6190fbe69ceed95bdcfb01c7faefa41f89b53b538da` |
| 5 | `05_korean_red_pine` | 안동 적송 | `assets/blender/nature/graffiti/png/05_korean_red_pine.png` | 1024×512 | `pending` | `7ee8c99621a05b6c45e76b5e5aae064286734c9c14ae8aebda3a7bce41ea7bdd` |
| 6 | `06_hangul_andong` | 안동 스로우업 | `assets/blender/nature/graffiti/png/06_hangul_andong.png` | 1024×512 | `pending` | `faf9d47f94434342564ba6e66b4587b55358c6893c9c1933d40a7f9b7988e2c6` |
| 7 | `07_hangul_jeonghadong` | 정하동 와일드스타일 | `assets/blender/nature/graffiti/png/07_hangul_jeonghadong.png` | 1024×512 | `pending` | `d33bdfe862ab2f2a0cf5366b5d3d2e19445ac3a0abeb693bdb5b66bd32066594` |
| 8 | `08_hangul_gangnam` | 강남 지오메트릭 | `assets/blender/nature/graffiti/png/08_hangul_gangnam.png` | 1024×512 | `pending` | `0c44b140869f1d5f4ab68dcbb067bc707d2199f1137ad9d040151ef327715035` |
| 9 | `09_spring_butterflies` | 5월 봄나비 | `assets/blender/nature/graffiti/png/09_spring_butterflies.png` | 1024×512 | `pending` | `352cd86114caf649c0c21c542cd7a98d8e016db36f993cdfdf48740ba40bc92a` |
| 10 | `10_dosan_rooflines` | 안동 기와지붕 | `assets/blender/nature/graffiti/png/10_dosan_rooflines.png` | 1024×512 | `pending` | `86db55baa7095f85510bf45003f9866be355a3b843c0e118dcaea56f32adf37a` |
| 11 | `11_folk_festival_ribbons` | 안동 탈춤 상모 | `assets/blender/nature/graffiti/png/11_folk_festival_ribbons.png` | 1024×512 | `pending` | `dd471948bbd25f88c99af0cbce417ac644cb9220a776cd1dbf2a10684f122048` |
| 12 | `12_sun_river_valley` | 안동 강변 언덕 | `assets/blender/nature/graffiti/png/12_sun_river_valley.png` | 1024×512 | `pending` | `ef7ad038a00bc25c034ff792eacc94032a5e7d6cb917742e1ef280205b64e6bc` |
| 13 | `13_school_collage` | 정하동 꿈나무 벽화 | `assets/blender/nature/graffiti/png/13_school_collage.png` | 1024×512 | `pending` | `3efbf36f4695e28dffc0b74f67fa10b6ae87d55bea494ca6e0cc9c2012811d32` |
| 14 | `14_river_koi_lotus` | 낙동강 잉어와 연잎 | `assets/blender/nature/graffiti/png/14_river_koi_lotus.png` | 1024×512 | `pending` | `051f6b454dfa2c0be48cbd0636349b6a0f1a8a6f843eb04c478355845d67a315` |
