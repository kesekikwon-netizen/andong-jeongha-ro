# 외부에서 가져온 자산

모두 Roblox Creator Store 의 무료 자산이다. 모델은 스크립트가 없는 것만 쓰고, 넣을 때 스크립트를 지운다.

| 쓰는 곳 | 자산 ID | 이름 (올린 사람) | 확인한 날 |
|---|---|---|---|
| 소나무·왜성 소나무·고사리 관목 | 8205214267 | RedwoodTree-Var01 (lekhiv) | 2026-12-26 |
| 활엽 가로수·은행나무·회양목·철쭉·화분 식생 | 98950444096614 | (PBR) Realistic Oak Trees Pack Free (Letaij) | 2026-12-26 |
| 자동차 엔진 소리 | 100103543982989 | SpartanXGeneral | 2026-12-26 |
| 경적·미끄럼·문 소리 | 9113019260, 9120399077, 9113204879 | Pro Sound Effects | 2026-12-26 |

나무와 소형 관목·화분 본보기(`Tree_*`, `Shrub_*`)는 `scripts/studio/tree_templates.luau` 로 다시 만들며, 런타임/빌드 시 `MeshTemplates.ensurePlantTemplates()` 가 기존 `Tree_*` PBR 알파-컷아웃 잎 메시에서 `Shrub_*` 를 자동 파생한다.
