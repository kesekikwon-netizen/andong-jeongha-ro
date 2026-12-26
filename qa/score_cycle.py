#!/usr/bin/env py -3
"""Cycle 1 웨이포인트 채점기.

qa/waypoints.json (정의)와 Studio 실촬영 채점 파일 (qa/scores/cycle1_scores.json 등)을
읽어 전 웨이포인트 95%+, 랜드마크 100%, 회귀 0건 판정을 내린다.

  py -3 qa/score_cycle.py qa/scores/cycle1_scores.json
  py -3 qa/score_cycle.py qa/scores/cycle1_scores.json --thresholds 0.9

Studio 채점 파일 형식 (data/scores/cycle2_scores.json 과 같은 관습):
{
  "date": "2026-11-27",
  "cycle": 1,
  "waypoints": {
    "wp-gate-front": {
      "checklist": { "정문 위치/폭": "O", "교사동 층수": "O", ... },
      "landmarks": { "정문": "O", "교사동": "O", ... },
      "regressions": ["담장 높이 간격 벌어짐"],   # 생략 가능
      "score": "4/4 (100%)"                       # 생략 가능 (계산해 비교)
    },
    ...
  }
}

판정 규칙 (docs/STANDING_ORDERS.md #5):
- 전 waypoint 체크리스트 O 비율 >= thresholds.waypoint_score_min (기본 0.95)
- 랜드마크(waypoints.json 의 landmarks)는 전부 "O" (100%)
- 회귀(regressions) 총합 <= thresholds.regression_max (기본 0)
- 채점 파일에 정의에 없는 waypoint/항목이 있으면 경고 (정의를 갱신하라는 뜻)
- exit 0 = 통과, exit 1 = 미달/파손, exit 2 = 입력 파일 오류
"""

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEF_PATH = ROOT / "qa" / "waypoints.json"

O_MARKS = {"O", "o", "OK", "PASS", "Y", "YES", "TRUE"}
X_MARKS = {"X", "NO", "FAIL", "N", "FALSE"}
PENDING = {"?", "TODO", "PENDING"}

EXIT_OK, EXIT_FAIL, EXIT_INPUT = 0, 1, 2


def load_json(path: Path) -> dict:
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except FileNotFoundError:
        print(f"[error] 파일 없음: {path}", file=sys.stderr)
        raise SystemExit(EXIT_INPUT)
    except json.JSONDecodeError as e:
        print(f"[error] JSON 파싱 실패: {path}: {e}", file=sys.stderr)
        raise SystemExit(EXIT_INPUT)
    if not isinstance(data, dict):
        print(f"[error] JSON 루트가 객체가 아님: {path}", file=sys.stderr)
        raise SystemExit(EXIT_INPUT)
    return data


def mark_status(value) -> str:
    """체크 값("O", "X", "O (근거...)", "O (100%)" 등)을 O/X/pending 으로 분류."""
    if isinstance(value, bool):
        return "O" if value else "X"
    text = str(value).strip()
    head = text.split()[0].rstrip(",.") if text else ""
    for token, first in ((head, True), (text.upper(), False)):
        if first and token.upper() in O_MARKS:
            return "O"
        if token.upper() in X_MARKS:
            return "X"
        if token.upper() in PENDING:
            return "?"
    if head.upper() in O_MARKS:
        return "O"
    if head.upper() in X_MARKS:
        return "X"
    if head.upper() in PENDING:
        return "?"
    return "?"


def parse_score(text: str):
    m = re.search(r"(\d+)\s*/\s*(\d+)", text)
    if not m:
        return None
    got, total = int(m.group(1)), int(m.group(2))
    return got / total if total else None


def pct(ratio: float) -> str:
    return f"{ratio * 100:.1f}%"


def main() -> int:
    ap = argparse.ArgumentParser(description="Cycle 1 웨이포인트 채점기")
    ap.add_argument("scores", help="Studio 실촬영 채점 JSON 경로")
    ap.add_argument(
        "--thresholds",
        type=float,
        default=None,
        help="웨이포인트 최소 점수(0~1). 기본은 waypoints.json 의 thresholds 따름",
    )
    args = ap.parse_args()

    defn = load_json(DEF_PATH)
    scores = load_json(Path(args.scores))

    th = defn.get("thresholds", {})
    wp_min = float(
        args.thresholds
        if args.thresholds is not None
        else th.get("waypoint_score_min", 0.95)
    )
    lm_min = float(th.get("landmark_score_min", 1.0))
    reg_max = int(th.get("regression_max", 0))

    defs = {w["id"]: w for w in defn.get("waypoints", [])}
    got = scores.get("waypoints", {})
    if not isinstance(got, dict) or not got:
        print("[error] 채점 파일에 waypoints 객체가 없거나 비어 있음", file=sys.stderr)
        return EXIT_INPUT

    rows = []  # (id, ratio, n_pass, n_total)
    fails = []  # (id, 문제 요약)
    unknown_in_scores = []
    regress_total = 0

    for wid in defs:
        if wid not in got:
            fails.append((wid, "채점 파일에 웨이포인트 없음"))
            rows.append((wid, 0.0, 0, len(defs[wid].get("checklist", []))))
            continue
        entry = got[wid]
        if not isinstance(entry, dict):
            fails.append((wid, "웨이포인트 채점이 객체가 아님"))
            continue

        # 1) 체크리스트
        checklist = defs[wid].get("checklist", [])
        cl = entry.get("checklist", {})
        n_pass, n_total = 0, 0
        for item in checklist:
            n_total += 1
            status = mark_status(cl.get(item, "?"))
            if status == "O":
                n_pass += 1
            elif status == "X":
                fails.append((wid, f"체크 X: {item}"))
            else:
                fails.append((wid, f"체크 미정: {item}"))
        # 정의에 없는 항목이 채점에 끼어 있으면 정의 갱신 대상으로만 기록
        for key in cl:
            if key not in checklist:
                unknown_in_scores.append((wid, key))
        ratio = (n_pass / n_total) if n_total else 0.0
        rows.append((wid, ratio, n_pass, n_total))

        # 2) 채점 파일의 score 문자열과 재계산 비교 (불일치는 경고)
        claimed = (
            parse_score(str(entry.get("score", ""))) if entry.get("score") else None
        )
        if claimed is not None and abs(claimed - ratio) > 0.01:
            print(
                f"[warn] {wid}: score 문자열 {pct(claimed)} != 재계산 {pct(ratio)}",
                file=sys.stderr,
            )

        # 3) 랜드마크 (전부 O 여야 한다)
        landmarks = defs[wid].get("landmarks", [])
        lm = entry.get("landmarks", {})
        lm_total = len(landmarks)
        lm_pass = 0
        for name in landmarks:
            status = mark_status(lm.get(name, "?"))
            if status == "O":
                lm_pass += 1
            elif status == "X":
                fails.append((wid, f"랜드마크 X: {name}"))
            else:
                fails.append((wid, f"랜드마크 미정: {name}"))
        for key in lm:
            if key not in landmarks:
                unknown_in_scores.append((wid, f"landmark:{key}"))
        if lm_total and (lm_pass / lm_total) < lm_min:
            fails.append((wid, f"랜드마크 {lm_pass}/{lm_total} < {pct(lm_min)}"))

        # 4) 회귀
        regressions = entry.get("regressions", [])
        if isinstance(regressions, list):
            regress_total += len(regressions)
            for r in regressions:
                fails.append((wid, f"회귀: {r}"))

    # 채점에만 있고 정의에 없는 웨이포인트 → 정의를 갱신하라는 경고
    for wid in got:
        if wid not in defs:
            unknown_in_scores.append((wid, "정의에 없는 웨이포인트"))

    # ── 요약 ─────────────────────────────────────────────────────────────
    summary = {
        "definition": str(DEF_PATH.relative_to(ROOT)),
        "scores_file": args.scores,
        "thresholds": {
            "waypoint_min": wp_min,
            "landmark_min": lm_min,
            "regression_max": reg_max,
        },
        "waypoints": {
            wid: {
                "ratio": round(ratio, 4),
                "pass": f"{n_pass}/{n_total}",
                "ok": ratio >= wp_min,
            }
            for wid, ratio, n_pass, n_total in rows
        },
        "regressions_total": regress_total,
        "unknown_items": [f"{wid}: {item}" for wid, item in unknown_in_scores],
        "fail_count": len(fails),
        "passed": not fails and regress_total <= reg_max and len(rows) == len(defs),
    }
    print(json.dumps(summary, ensure_ascii=False, indent=2))

    if fails:
        print("\n-- 미달 항목 --")
        for wid, msg in fails:
            print(f"  {wid}: {msg}")
    if unknown_in_scores:
        print("\n-- 정의 갱신 대상 (qa/waypoints.json) --")
        for wid, item in unknown_in_scores:
            print(f"  {wid}: {item}")
    print()
    verdict = "PASS" if summary["passed"] else "FAIL"
    wp_ok = sum(1 for w in summary["waypoints"].values() if w["ok"])
    print(
        f"[{verdict}] waypoint {wp_ok}/{len(defs)} >= {pct(wp_min)}, "
        f"회귀 {regress_total} (허용 {reg_max}), 미달 {len(fails)}건"
    )
    return EXIT_OK if summary["passed"] else EXIT_FAIL


if __name__ == "__main__":
    sys.exit(main())
