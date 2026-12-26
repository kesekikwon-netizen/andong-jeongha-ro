# Uploaded / Staged Meshes — Lane `signs`

Generator script: `assets/blender/signs/build_sign_meshes.py` (Blender 5.2.6 LTS headless, meter scale, Y-up glTF 2.0 binary).
Status: `upload_directories` is currently empty per `ORDER.yaml` `upload_note` (requires owner action in Assistant Settings -> MCP Permissions -> Local file access). Runtime code (`Scene1SignKit.luau`, `Scene1Shopfront.luau`) currently builds clean parametric fallbacks so there is zero visual breakage while upload permission is pending.

| Template Name | Local Source | Bytes | SHA-256 | Asset ID | Status |
|---|---|---:|---|---|---|
| `SignAwningScalloped` | `assets/blender/signs/korean_awning_scalloped.glb` | 8,892 | `9424F97A4ABF988C7647522C6DB1E0C055570DC6AA90781EBBB2E67EFBD63F04` | pending | `staged_ready_for_upload` |
| `SignProjectingBracket` | `assets/blender/signs/korean_projecting_bracket.glb` | 16,416 | `6ABC95D95577887A10D0A7FF630262CA79167E19430126BD46D0876AEE8959F7` | pending | `staged_ready_for_upload` |
| `SignBarberPole` | `assets/blender/signs/korean_barber_pole.glb` | 33,216 | `39578E78BA3F6193E57B171DB88D8355277954FFD01C3A70136B289A03192371` | pending | `staged_ready_for_upload` |


## Playground meshes (`owner_playground`, original designs, no brand copies, no logos, no text)

Generator script: `assets/blender/signs/build_playground_meshes.py` (Blender 5.2.6 LTS headless, one process, meter scale, Y-up glTF 2.0 binary, single mesh + single node + UV0 + normals per file, no embedded textures, each file <= 4,000 triangles). The Luau playground builders keep fully playable part-built fallbacks, so nothing depends on these uploads. `upload_directories` is still empty: status stays `staged_ready_for_upload`; each file is uploaded once, only after the owner opens the folder.

| Template Name | Local Source | Bytes | SHA-256 | Asset ID | Status |
|---|---|---:|---|---|---|
| `PlaygroundCastleRoof` | `assets/blender/signs/playground_castle_roof.glb` | 87,884 | `EA5C539D525F5B1B0CA21DA1C26AB5FFAA77FD389F54F8A0F487A3A87BCCFE3E` | pending | `staged_ready_for_upload` |
| `PlaygroundTubeSlideBend` | `assets/blender/signs/playground_tube_slide_bend.glb` | 57,644 | `01B2CECC032619D204A32C385BA3DE72DA3E965DB478483C23854944F99D66DB` | pending | `staged_ready_for_upload` |
| `PlaygroundSpringWhale` | `assets/blender/signs/playground_spring_whale.glb` | 102,104 | `EB593107BDEE6F8C9ABCB8AA74253DDFAAA960C1E1BD5B2ABD07C80DEAB56A07` | pending | `staged_ready_for_upload` |
| `PlaygroundBasketNest` | `assets/blender/signs/playground_basket_nest.glb` | 92,764 | `DDAB7C5A76B59FCE15A3DDA81AEACF1918A39A74EDA08B7233E3155A8D027232` | pending | `staged_ready_for_upload` |

| Template Name | Triangles | Materials | Extent (m, Blender X x Y x Z; Z up) | Origin / pivot | Use |
|---|---:|---:|---|---|---|
| `PlaygroundCastleRoof` | 2,436 | 4 (roof tile, fascia timber, underside, brass finial) | 3.26 x 3.26 x 1.63 | centre of the eave line (Z = 0), apex +Z | scalloped pagoda-style hip roof cap for a climbing-castle tower (3.2 m square eave) |
| `PlaygroundTubeSlideBend` | 1,920 | 3 (outer shell, steel flanges, inner glide) | 1.67 x 1.67 x 1.30 | centre of the inlet ring, tube heads +X, bends toward +Y, descends 0.40 m | 90 degree enclosed tube-slide elbow (inner diameter 0.77 m, bend radius 1.10 m) |
| `PlaygroundSpringWhale` | 3,128 | 6 | 1.48 x 0.72 x 0.99 | centre of the base plate underside (Z = 0), nose points +X | whale spring rider (Commit 2); coil spring + handle bar included |
| `PlaygroundBasketNest` | 3,328 | 4 (woven outer, rim, inner, rope-post steel) | 1.27 x 1.27 x 0.37 | centre of the shell underside (Z = 0) | woven saucer / nest swing shell, four rope-clip posts on the rim |

Verification (`scratch/verify_glb.py`, run 2026-12-26): every file starts with `glTF` v2 magic, declared length equals file length, JSON chunk parses, one mesh / one node, POSITION + NORMAL + TEXCOORD_0 on every primitive, all triangle counts <= 4,000, no embedded images. Workbench preview renders were looked at before staging (castle roof, tube elbow, whale, basket nest).
