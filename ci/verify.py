#!/usr/bin/env py -3
"""Windows/Linux 공용 로컬 통합 검증 게이트.

  py -3 ci/verify.py

실행 단계:
  1. stylua --check src        (포맷 검사)
  2. selene src                (린트)
  3. rojo build -o <temp>      (빌드 산출물은 temp 에 만들고 항상 삭제)
  4. Python 단위테스트         (qa/score_cycle.py 셀프테스트: 전 O/회귀 0 샘플 PASS,
                                X·회귀 샘플 FAIL 종료코드 확인)

계약: 모든 단계 통과 시 종료 코드 0, 하나라도 실패하면 비 0. 진행은 JSON 요약으로 출력.
도구(stylua/selene/rojo)가 PATH 에 없으면 해당 단계를 "missing" 으로 기록하고 실패 처리한다
(--skip stylua,selene 로 예외적으로 건너뛸 수 있다).
"""

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

EXIT_OK, EXIT_FAIL = 0, 1


def run_step(name: str, argv: list, timeout_s: float = 300) -> dict:
    """외부 명령 1개를 실행하고 단계 결과 딕셔너리를 돌려준다."""
    if shutil.which(argv[0]) is None:
        return {
            "step": name,
            "cmd": " ".join(argv),
            "returncode": None,
            "status": "missing",
            "output_tail": f"executable not found: {argv[0]}",
        }
    try:
        proc = subprocess.run(
            argv,
            cwd=str(ROOT),
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=timeout_s,
        )
        out = (proc.stdout or "") + (proc.stderr or "")
        return {
            "step": name,
            "cmd": " ".join(argv),
            "returncode": proc.returncode,
            "status": "ok" if proc.returncode == 0 else "fail",
            "output_tail": out.strip()[-2000:],
        }
    except subprocess.TimeoutExpired:
        return {
            "step": name,
            "cmd": " ".join(argv),
            "returncode": None,
            "status": "fail",
            "output_tail": f"timeout after {timeout_s}s",
        }
    except OSError as e:
        return {
            "step": name,
            "cmd": " ".join(argv),
            "returncode": None,
            "status": "fail",
            "output_tail": str(e),
        }


def python_selftest(python: str) -> dict:
    """qa/score_cycle.py 셀프테스트: PASS 샘플 exit 0, X/회귀 샘플 exit 1 확인."""
    scorer = ROOT / "qa" / "score_cycle.py"
    good = ROOT / "qa" / "scores" / "cycle1_selftest.json"

    # 나쁜 샘플은 임시 디렉토리에 만든다(저장소에 남기지 않는다).
    tmpdir = tempfile.mkdtemp(prefix="verify_cycle1_")
    bad_path = Path(tmpdir) / "bad_scores.json"
    try:
        good_data = json.loads(good.read_text(encoding="utf-8"))
        wps = good_data["waypoints"]
        # 첫 웨이포인트: 체크 하나 X, 회귀 하나 추가
        first = next(iter(wps))
        cl = wps[first]["checklist"]
        cl[next(iter(cl))] = "X"
        wps[first]["regressions"] = ["셀프테스트 회귀 1건"]
        bad_path.write_text(json.dumps(good_data, ensure_ascii=False), encoding="utf-8")

        results = []
        for label, path, want in (
            ("pass-sample", str(good), 0),
            ("fail-sample", str(bad_path), 1),
        ):
            try:
                proc = subprocess.run(
                    [python, str(scorer), path],
                    cwd=str(ROOT),
                    capture_output=True,
                    text=True,
                    encoding="utf-8",
                    errors="replace",
                    timeout=120,
                )
                rc = proc.returncode
            except (subprocess.TimeoutExpired, OSError) as e:
                rc, tail = 1, str(e)
            else:
                tail = ((proc.stdout or "") + (proc.stderr or ""))[-600:]
            results.append(
                {
                    "case": label,
                    "returncode": rc,
                    "expected": want,
                    "ok": rc == want,
                    "output_tail": tail.strip(),
                }
            )
        ok = all(r["ok"] for r in results)
        return {
            "step": "python-selftest",
            "cmd": f"{python} qa/score_cycle.py <samples>",
            "returncode": 0 if ok else 1,
            "status": "ok" if ok else "fail",
            "cases": results,
            "output_tail": "",
        }
    except (OSError, json.JSONDecodeError) as e:
        return {
            "step": "python-selftest",
            "cmd": f"{python} qa/score_cycle.py <samples>",
            "returncode": 1,
            "status": "fail",
            "cases": [],
            "output_tail": str(e),
        }
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


def main() -> int:
    ap = argparse.ArgumentParser(description="로컬 통합 검증 게이트")
    ap.add_argument(
        "--skip", default="", help="건너뛸 단계(쉼표): stylua,selene,rojo,selftest"
    )
    args = ap.parse_args()
    skip = {s.strip() for s in args.skip.split(",") if s.strip()}

    steps = []
    if "stylua" not in skip:
        steps.append(run_step("stylua-check", ["stylua", "--check", "src"]))
    if "selene" not in skip:
        steps.append(run_step("selene", ["selene", "src"]))

    tmpdir = None
    if "rojo" not in skip:
        tmpdir = tempfile.mkdtemp(prefix="verify_rojo_")
        out_rbxl = os.path.join(tmpdir, "build.rbxl")
        steps.append(
            run_step("rojo-build", ["rojo", "build", "-o", out_rbxl], timeout_s=600)
        )
        # 임시 .rbxl 은 검증 산출물이 아니므로 항상 삭제한다.
        shutil.rmtree(tmpdir, ignore_errors=True)
        tmpdir = None

    python = "python3" if os.name != "nt" else sys.executable
    if "selftest" not in skip:
        steps.append(python_selftest(python))

    all_ok = bool(steps) and all(s["status"] == "ok" for s in steps)
    summary = {
        "root": str(ROOT),
        "passed": all_ok,
        "steps": [{k: v for k, v in s.items() if k != "cases"} for s in steps],
    }
    print(json.dumps(summary, ensure_ascii=False, indent=2))

    # 실패 단계의 출력 꼬리는 사람이 읽게 그대로 남긴다.
    for s in steps:
        if s["status"] != "ok":
            tail = s.get("output_tail", "")
            if tail:
                print(f"\n-- {s['step']} 출력 --\n{tail}")
    for s in steps:
        for case in s.get("cases", []):
            if not case["ok"]:
                print(
                    f"\n-- selftest {case['case']} --\n"
                    f"returncode={case['returncode']} expected={case['expected']}\n"
                    f"{case['output_tail']}"
                )

    print()
    marks = " ".join(f"[{s['step']}:{s['status']}]" for s in steps)
    print(f"[{'PASS' if all_ok else 'FAIL'}] {marks}")
    return EXIT_OK if all_ok else EXIT_FAIL


if __name__ == "__main__":
    sys.exit(main())
