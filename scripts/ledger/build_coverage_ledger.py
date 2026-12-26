#!/usr/bin/env python3
"""406동 + 학교/시설 단일 커버리지 원장 생성. 실행: py -3 scripts/ledger/build_coverage_ledger.py

원장(data/coverage/ledger.json) 레코드:
  * id / name / kind / source — VWorldBlocks(406동) + Blocks(학교·가로시설)
  * stage: unsurveyed | vworld | roadview | interior | interactive
      - unsurveyed : 로드뷰 도달·VWorld 폴리곤 모두 없음 (원장에서만 쓰는 예비 단계)
      - vworld     : VWorld 폴리곤으로 건물 자동 생성(verified=false)
      - roadview   : 로드뷰 관측으로 외관/간판 검증(RoadviewShops.verified=true)
      - interior   : 1층 실내까지 확정(RoadviewShops.interior 가 SHOP_KINDS 업종)
      - interactive: 실제 출입·이용 가능한 랜드마크(학교 등, Blocks verified=true)
  * verified: 데이터 상태 정직 표기

정직 표기 대상:
  * 중복 키: 이름 키 "강남5길 53"이 vw-202(본관)+vw-203(별관) 2개 폴리곤에 매칭 —
    RoadviewShops에는 이름 키(본관)와 id 키 vw-203-048498(별관)이 각각 존재. 원장은
    nameKey/vw id 키 양쪽을 기록하고 duplicateOf 로 연결한다.
  * 고아 키: RoadviewShops 키 중 VWorldBlocks id/name 어디에도 없는 키. (현재 0건이면
    orphans: [] 로 기록, 나중에 생기면 여기서 잡힌다.)

게이트: 중복·고아는 실패가 아니라 원장에 기록하고 요약에 드러낸다(데이터 상태 정직 표기).
"""

from __future__ import annotations

import io
import json
import os
import re
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
VWORLD_PATH = os.path.join(ROOT, "src", "shared", "Data", "VWorldBlocks.luau")
BLOCKS_PATH = os.path.join(ROOT, "src", "shared", "Data", "Blocks.luau")
RV_PATH = os.path.join(ROOT, "src", "shared", "Data", "RoadviewShops.luau")
RULES_PATH = os.path.join(ROOT, "src", "shared", "Data", "ShopInteriorRules.luau")
OUT_PATH = os.path.join(ROOT, "data", "coverage", "ledger.json")

# Interior.kit SHOP_KINDS (src/shared/Build/Kits/Interior.luau) 와 동일 목록
SHOP_KINDS = {
    "snack",
    "restaurant",
    "cafe",
    "mart",
    "pharmacy",
    "boutique",
    "salon",
    "laundry",
    "office",
    "clinic",
    "academy",
    "music",
    "gym",
}


def load_vworld() -> list[dict]:
    text = open(VWORLD_PATH, encoding="utf-8").read()
    recs: list[dict] = []
    for m in re.finditer(
        r'id = "([^"]+)",\s*\n\t\tname = "([^"]*)",\s*\n\t\tkind = "([^"]+)",\s*\n'
        r"\t\tverified = (\w+),",
        text,
    ):
        rid, name, kind, ver = m.groups()
        recs.append(
            {
                "id": rid,
                "name": name,
                "kind": kind,
                "verified": ver == "true",
                "source": "vworld",
            }
        )
    return recs


def load_blocks() -> list[dict]:
    text = open(BLOCKS_PATH, encoding="utf-8").read()
    recs: list[dict] = []
    for m in re.finditer(
        r'id = "([^"]+)",\s*\n\s*name = "([^"]*)",\s*\n\s*kind = "([^"]+)",\s*\n\s*verified = (\w+)',
        text,
    ):
        rid, name, kind, ver = m.groups()
        recs.append(
            {
                "id": rid,
                "name": name,
                "kind": kind,
                "verified": ver == "true",
                "source": "handmade",
            }
        )
    return recs


def load_roadview() -> dict[str, dict]:
    """RoadviewShops 키 → { verified, interior }. 본문 파싱 실패 없이 정직하게."""
    text = open(RV_PATH, encoding="utf-8").read()
    out: dict[str, dict] = {}
    for m in re.finditer(r'\n\t\["([^"]+)"\] = \{(.*?)\n\t\},', text, re.S):
        key, body = m.groups()
        out[key] = {
            "verified": "verified = true" in body,
            "interior": (
                re.search(r'interior = "([^"]+)"', body).group(1)
                if re.search(r'interior = "([^"]+)"', body)
                else None
            ),
        }
    return out


def main() -> int:
    vw = load_vworld()
    blocks = load_blocks()
    rv = load_roadview()

    id_set = {r["id"] for r in vw}
    name_set = {r["name"] for r in vw}
    # 이름 → id 목록(동명 폴리곤 대응)
    name2ids: dict[str, list[str]] = {}
    for r in vw:
        name2ids.setdefault(r["name"], []).append(r["id"])

    # ── 중복 키 / 고아 키 조사 ───────────────────────────────────────────
    duplicates: list[dict] = []
    orphans: list[str] = []
    for key in rv:
        if key in id_set:
            continue
        if key in name_set:
            if len(name2ids[key]) > 1:
                duplicates.append(
                    {
                        "key": key,
                        "matchedIds": name2ids[key],
                        "note": (
                            "이름 키가 동명 폴리곤 2건에 매칭 — RoadviewShops 에 id 키 병기 권장"
                        ),
                    }
                )
            continue
        orphans.append(key)

    # ── 원장 레코드 생성 ─────────────────────────────────────────────────
    entries: list[dict] = []
    # VWorld 406동
    covered_ids: set[str] = set()
    for r in vw:
        facts = rv.get(r["id"])
        key_used = r["id"]
        if facts is None and r["name"] in rv:
            facts = rv[r["name"]]
            key_used = r["name"]
        stage = "vworld"
        verified = r["verified"]
        interior = None
        rv_verified = None
        if facts is not None:
            covered_ids.add(r["id"])
            rv_verified = facts["verified"]
            if rv_verified:
                verified = True
            if facts["interior"] and facts["interior"] in SHOP_KINDS:
                interior = facts["interior"]
                stage = "interior"
            else:
                stage = "roadview"
        entries.append(
            {
                "id": r["id"],
                "name": r["name"],
                "kind": r["kind"],
                "source": "vworld",
                "stage": stage,
                "verified": verified,
                "roadviewKey": key_used if facts else None,
                "roadviewVerified": rv_verified,
                "interior": interior,
            }
        )
    # 이름 키가 여러 id를 커버하는 경우: 이름 키로만 잡힌 id도 커버 처리
    for key, facts in rv.items():
        if key in id_set or key not in name_set:
            continue
        for vid in name2ids.get(key, []):
            covered_ids.add(vid)
    # 학교·가로시설(Blocks)
    for r in blocks:
        interactive = r["verified"] and r["kind"] in ("school",)
        entries.append(
            {
                "id": r["id"],
                "name": r["name"],
                "kind": r["kind"],
                "source": "handmade",
                "stage": "interactive" if interactive else "vworld",
                "verified": r["verified"],
                "roadviewKey": None,
                "roadviewVerified": None,
                "interior": None,
            }
        )

    stage_counts: dict[str, int] = {}
    for e in entries:
        stage_counts[e["stage"]] = stage_counts.get(e["stage"], 0) + 1

    total = len(entries)
    roadview_total = stage_counts.get("roadview", 0) + stage_counts.get("interior", 0)
    interior_total = stage_counts.get("interior", 0)
    uncovered = [r["id"] for r in vw if r["id"] not in covered_ids]

    ledger = {
        "generatedAt": "2026-11-27",
        "sourceFiles": {
            "vworldBlocks": "src/shared/Data/VWorldBlocks.luau",
            "blocks": "src/shared/Data/Blocks.luau",
            "roadviewShops": "src/shared/Data/RoadviewShops.luau",
            "shopInteriorRules": "src/shared/Data/ShopInteriorRules.luau",
        },
        "stageOrder": ["unsurveyed", "vworld", "roadview", "interior", "interactive"],
        "summary": {
            "total": total,
            "vworldBuildings": len(vw),
            "handmadeBlocks": len(blocks),
            "stages": stage_counts,
            "roadviewCovered": roadview_total,
            "interiorCovered": interior_total,
            "interactive": stage_counts.get("interactive", 0),
            "roadviewUncovered": len(vw) - roadview_total,
            "duplicateKeys": duplicates,
            "orphanKeys": orphans,
        },
        "entries": entries,
    }

    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    with open(OUT_PATH, "w", encoding="utf-8", newline="\n") as f:
        json.dump(ledger, f, ensure_ascii=False, indent=2)
        f.write("\n")

    print(f"원장 작성: {OUT_PATH}")
    print(f"  전체 {total}레코드 (VWorld {len(vw)} + Blocks {len(blocks)})")
    for st in ("unsurveyed", "vworld", "roadview", "interior", "interactive"):
        print(f"  {st}: {stage_counts.get(st, 0)}")
    print(f"  로드뷰 미커버(외관 미검증): {len(vw) - roadview_total}/{len(vw)}")
    print(
        f"  중복 키: {len(duplicates)}건 — " + ", ".join(d["key"] for d in duplicates)
    )
    print(
        f"  고아 키: {len(orphans)}건 — " + (", ".join(orphans) if orphans else "없음")
    )

    # 게이트: 전체 레코드가 stage/verified 를 정확히 가져야 한다
    bad = [
        e["id"]
        for e in entries
        if e["stage"]
        not in ("unsurveyed", "vworld", "roadview", "interior", "interactive")
        or not isinstance(e["verified"], bool)
    ]
    if bad:
        print(f"게이트 실패: stage/verified 무결성 위반 {len(bad)}건")
        return 1
    print("게이트 통과: 원장 무결성 OK (중복·고아는 데이터 상태로 기록)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
