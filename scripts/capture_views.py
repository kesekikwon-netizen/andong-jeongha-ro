"""Capture the 4 standard verification views (and optional extra) from the open Studio.
  py -3 scripts/capture_views.py <outdir> [view1,view2,...]
"""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mcp_driver import C
VIEWS = {
    "01_gate":  ([440, 7, 0], [370, 9, 18]),
    "02_shops": ([398, 7, -90], [445, 18, -230]),
    "03_apts":  ([-40, 8, -251], [-159, 50, -111]),
    "04_alley": ([1127, 6, 733], [1098, 9, 832]),
    "05_aerial": ([700, 260, 500], [150, 0, -50]),
    "06_night_shops": ([398, 7, -90], [445, 18, -230]),
    "07_alley_side": ([1100, 7, 520], [1180, 14, 620]),
}
extra = os.environ.get("RO_VIEWS_JSON")
if extra: VIEWS.update(json.loads(open(extra, encoding="utf-8").read()))
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
want = sys.argv[2].split(",") if len(sys.argv) > 2 else ["01_gate", "02_shops", "03_apts", "04_alley"]
c = C()
# 한글 글꼴(SurfaceGui) 비동기 로드 대기: 첫 캡처 전 ContentProvider 큐가 빌 때까지(최대 20초)
try:
    print("[fonts]", c.luau('local CP=game:GetService("ContentProvider") local t=os.clock() while CP.RequestQueueSize>0 and os.clock()-t<20 do task.wait(0.25) end task.wait(2) return "queue="..CP.RequestQueueSize.." waited="..math.floor(os.clock()-t)', 60))
except Exception as e:
    print("[fonts] wait failed", e)
try:
    for v in want:
        cam, look = VIEWS[v]
        print(c.capture(cam, look, os.path.join(out, v + ".png")))
finally:
    c.close()
