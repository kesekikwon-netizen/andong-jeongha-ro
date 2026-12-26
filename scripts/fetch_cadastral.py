#!/usr/bin/env python3
"""VWorld 공식 도시계획·연속지적도 레이어 수집 및 로컬 캐시 저장.

수집 대상 (정하동 코어 BOX(128.7270,36.5460,128.7370,36.5530)):
  - LP_PA_CBND_BUBUN (연속지적도: 필지/지목)
  - LT_C_UPISUQ151   (도시계획시설: 도로 MultiPolygon)
  - LT_C_UPISUQ153   (도시계획시설: 공간시설/공원/완충녹지 MultiPolygon)
  - LT_C_UQ111       (용도지역: 도시지역 MultiPolygon)

출력: data/observations/vworld_cadastral_core.json
"""

from __future__ import annotations

import json
import os
import sys
import urllib.parse
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data", "observations", "vworld_cadastral_core.json")

# scripts/vworld_import.py 와 동일한 환경 (환경변수 VWORLD_KEY 로 덮어쓰기 가능)
KEY = os.environ.get("VWORLD_KEY", "5B991E6E-EFBF-482F-AAE3-CBF3A9E84783")
DOMAIN = os.environ.get("VWORLD_DOMAIN", "www.dong-guk.or.kr")
BBOX = "BOX(128.7270,36.5460,128.7370,36.5530)"
ORIGIN_LAT, ORIGIN_LON = 36.549777, 128.731262

LAYERS = [
    ("LP_PA_CBND_BUBUN", "연속지적도(필지/지목)"),
    ("LT_C_UPISUQ151", "도시계획(도로)"),
    ("LT_C_UPISUQ153", "도시계획(공간시설/공원·완충녹지)"),
    ("LT_C_UQ111", "용도지역(도시지역)"),
]


def fetch_layer(code: str) -> list[dict]:
    feats: list[dict] = []
    page = 1
    while True:
        url = (
            "https://api.vworld.kr/req/data?service=data&version=2.0&request=GetFeature"
            f"&key={urllib.parse.quote(KEY)}&format=json&data={code}&crs=EPSG:4326"
            f"&size=1000&page={page}&domain={urllib.parse.quote(DOMAIN)}"
            "&geomFilter=" + urllib.parse.quote(BBOX)
        )
        with urllib.request.urlopen(url, timeout=30) as r:
            j = json.load(r)
        resp = j.get("response", {})
        status = resp.get("status")
        if status == "NOT_FOUND":
            break
        if status != "OK":
            raise RuntimeError(f"VWorld error for {code} page={page}: {resp}")
        rec = resp.get("record", {})
        pg = resp.get("page", {})
        fc = resp.get("result", {}).get("featureCollection", {})
        batch = fc.get("features", []) if isinstance(fc, dict) else []
        feats.extend(batch)
        cur_p = int(pg.get("current", page))
        tot_p = int(pg.get("total", 1))
        print(
            f"  {code} page {cur_p}/{tot_p}: +{len(batch)} (total={rec.get('total')})",
            file=sys.stderr,
        )
        if cur_p >= tot_p or not batch:
            break
        page += 1
    return feats


def main() -> None:
    out: dict = {
        "meta": {
            "bbox": BBOX,
            "originLat": ORIGIN_LAT,
            "originLon": ORIGIN_LON,
            "source": "VWorld DATA API 2.0",
        },
        "layers": {},
    }
    for code, desc in LAYERS:
        print(f"[fetch] {code} ({desc})", file=sys.stderr)
        feats = fetch_layer(code)
        out["layers"][code] = feats
        print(f"  -> {len(feats)} features", file=sys.stderr)

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False)
    size_kb = os.path.getsize(OUT) / 1024.0
    print(f"[done] wrote {OUT} ({size_kb:.1f} KB)")


if __name__ == "__main__":
    main()
