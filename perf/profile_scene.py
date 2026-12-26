#!/usr/bin/env py -3
"""씬 프로파일 리포트 템플릿/파서 (읽기 전용).

  # 템플릿 출력 (Studio execute_luau 에 붙여 넣을 Luau 생성)
  py -3 perf/profile_scene.py --template

  # Studio 에서 수집한 JSON 리포트 파싱 (exit 0 통과 / exit 1 예산 초과)
  py -3 perf/profile_scene.py --parse capture.json
  py -3 perf/profile_scene.py --parse capture.json --max-parts 260000 --max-models 8000

수집 Luau (Studio 의 execute_luau Edit 모드에서 실행)는 --template 결과 그대로 쓴다:
- Workspace.District 하위 파트/모델 수, 밤 조명 태그 수, 실내 수 등을 세어 JSON 문자열로 돌려준다.
- 씬을 전혀 수정하지 않는다(읽기 전용 계약).

리포트 JSON 형식 (수집 결과를 파일로 저장한 것):
{
  "captured_at": "2026-11-27T12:00:00Z",
  "stats": { "parts": 123456, "models": 3456, "night_lights": 210, "night_lens": 90,
             "interiors": 41, "street_lights": 68, "detail_parts": 15000 },
  "notes": "선택 텍스트"
}
"""

import argparse
import json
import os
import sys
from pathlib import Path

EXIT_OK, EXIT_FAIL, EXIT_INPUT = 0, 1, 2

# 성능 예산 기본값 (city-map-organization 스킬: 구역별 파트 수 정기 측정). 인자로 조정 가능.
DEFAULT_BUDGET = {
    "parts": 300_000,
    "models": 10_000,
    "night_lights": 600,
    "night_lens": 600,
}

COLLECT_LUAU = r"""
-- perf/profile_scene.py 템플릿: 읽기 전용 씬 통계 (수정 없음)
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")

local district = workspace:FindFirstChild("District")
local stats = {
	parts = 0,
	models = 0,
	night_lights = 0,
	night_lens = 0,
	interiors = 0,
	street_lights = 0,
	detail_parts = 0,
}

local function countModel(m)
	if m:GetAttribute("interior") ~= nil then
		stats.interiors += 1
	end
	local dp = m:GetAttribute("detailParts")
	if type(dp) == "number" then
		stats.detail_parts += dp
	end
end

if district then
	for _, d in ipairs(district:GetDescendants()) do
		if d:IsA("BasePart") then
			stats.parts += 1
		elseif d:IsA("Model") then
			stats.models += 1
			countModel(d)
		elseif d:IsA("SpotLight") then
			if CollectionService:HasTag(d, "NightLight") then
				stats.night_lights += 1
			end
		end
	end
	local sl = district:GetAttribute("streetLights")
	if type(sl) == "number" then
		stats.street_lights = sl
	end
end

for _, t in CollectionService:GetTagged("NightLight") do
	stats.night_lights += 1
end
for _, t in CollectionService:GetTagged("NightLens") do
	stats.night_lens += 1
end

return HttpService:JSONEncode(stats)
"""


def template() -> int:
    print(COLLECT_LUAU.strip())
    return EXIT_OK


def parse(path: str, budget: dict) -> int:
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except FileNotFoundError:
        print(f"[error] 파일 없음: {path}", file=sys.stderr)
        return EXIT_INPUT
    except json.JSONDecodeError as e:
        print(f"[error] JSON 파싱 실패: {e}", file=sys.stderr)
        return EXIT_INPUT

    stats = data.get("stats", data)  # stats 래퍼 없이 바로 수집 JSON 인 경우도 받는다
    if not isinstance(stats, dict):
        print("[error] stats 객체를 찾지 못함", file=sys.stderr)
        return EXIT_INPUT

    rows, over = [], []
    for key, cap in budget.items():
        val = stats.get(key)
        if not isinstance(val, (int, float)):
            over.append(key)
            rows.append((key, None, cap, "MISSING"))
            continue
        ok = val <= cap
        rows.append((key, int(val), cap, "ok" if ok else "OVER"))
        if not ok:
            over.append(key)

    print(
        json.dumps(
            {"file": os.path.basename(path), "budget": budget, "stats": stats},
            ensure_ascii=False,
            indent=2,
        )
    )
    print()
    for key, val, cap, mark in rows:
        shown = "?" if val is None else f"{val:>9}"
        print(f"  {key:<14} {shown} / {cap:>9}  {mark}")
    if over:
        print(f"[FAIL] 예산 초과: {', '.join(over)}")
        return EXIT_FAIL
    print("[PASS] 전 항목 예산 이내")
    return EXIT_OK


def main() -> int:
    ap = argparse.ArgumentParser(description="읽기 전용 씬 프로파일 리포트 템플릿/파서")
    ap.add_argument(
        "--template", action="store_true", help="Studio 수집용 Luau 템플릿 출력"
    )
    ap.add_argument("--parse", default="", help="수집 리포트 JSON 파싱")
    ap.add_argument("--max-parts", type=int, default=DEFAULT_BUDGET["parts"])
    ap.add_argument("--max-models", type=int, default=DEFAULT_BUDGET["models"])
    ap.add_argument(
        "--max-night-lights", type=int, default=DEFAULT_BUDGET["night_lights"]
    )
    args = ap.parse_args()

    budget = {
        "parts": args.max_parts,
        "models": args.max_models,
        "night_lights": args.max_night_lights,
    }
    if args.template:
        return template()
    if args.parse:
        return parse(args.parse, budget)
    ap.print_help()
    return EXIT_OK


if __name__ == "__main__":
    sys.exit(main())
