#!/usr/bin/env python3
"""andong_crs 단위테스트. 실행: py -3 scripts/geo/test_andong_crs.py

검증 항목:
1. TM 투영 왕복 오차 < 1mm (EPSG:5179 ↔ 위경도)
2. 로컬 좌표 왕복 오차 < 1mm (로컬 ↔ 위경도 ↔ 로컬)
3. 원점 항등: to_local(OriginLatLon) == (0, 0)
4. 격자 회전: 동쪽 1000m → 로컬 (993.57, -113.20) (θ=6.5°, cos/sin 정합)
5. 남쪽 1000m → 로컬 (-113.20, 993.57)
6. 스터드 변환: 3.5714 stud/m 왕복
7. 축 방향 정합: +X=동(진동쪽 +x), +Z=남(+z)
"""

from __future__ import annotations

import io
import math
import sys

sys.path.insert(0, "scripts/geo")
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")

import andong_crs as crs  # noqa: E402

FAILURES: list[str] = []


def check(name: str, cond: bool, detail: str = "") -> None:
    if cond:
        print(f"  PASS {name}")
    else:
        FAILURES.append(f"{name} {detail}")
        print(f"  FAIL {name} {detail}")


def main() -> int:
    print("== 1. TM 투영 왕복 오차 (EPSG:5179 ↔ 위경도) ==")
    samples = [
        ("원점(정문 서측 기준점)", crs.ORIGIN_LAT, crs.ORIGIN_LON),
        ("강남1길 남측", 36.5456, 128.7280),
        ("충효로 동측", 36.5540, 128.7380),
        ("북측 외곽", 36.5530, 128.7270),
        ("서측 외곽", 36.5470, 128.7240),
    ]
    worst = 0.0
    for label, lat, lon in samples:
        e, n = crs.geog_to_epsg5179(lat, lon)
        lat2, lon2 = crs.epsg5179_to_geog(e, n)
        err_m = math.hypot(
            (lat2 - lat) * 111320, (lon2 - lon) * 111320 * math.cos(math.radians(lat))
        )
        worst = max(worst, err_m)
        print(f"  {label}: ({e:.3f}, {n:.3f}) 왕복오차 = {err_m * 1000:.6f} mm")
        check(f"tm_roundtrip:{label}", err_m * 1000 < 1.0, f"err={err_m * 1000:.6f}mm")

    print("== 2. 로컬 좌표 왕복 오차 (< 1mm) ==")
    local_samples = [
        (0.0, 0.0),
        (104.8, 4.7),
        (114.9, -11.6),
        (-89.9, 347.1),
        (261.2, 357.4),
        (-360.0, -300.0),
        (500.0, 400.0),
    ]
    worst_local = 0.0
    for x, z in local_samples:
        lat, lon = crs.local_to_geog(x, z)
        x2, z2 = crs.geog_to_local(lat, lon)
        err = math.hypot(x2 - x, z2 - z)
        worst_local = max(worst_local, err)
        print(
            f"  local({x:.1f},{z:.1f}) → 위경도({lat:.7f},{lon:.7f}) → ({x2:.6f},{z2:.6f}) err={err * 1000:.6f}mm"
        )
        check(f"local_roundtrip:({x},{z})", err * 1000 < 1.0, f"err={err * 1000:.6f}mm")

    print("== 3. 원점 항등 ==")
    x0, z0 = crs.geog_to_local(crs.ORIGIN_LAT, crs.ORIGIN_LON)
    check("origin_identity", abs(x0) < 1e-6 and abs(z0) < 1e-6, f"=({x0},{z0})")

    print("== 4. 격자 회전 6.5° (동쪽/남쪽 1000m) ==")
    ex0, ny0 = crs.geog_to_epsg5179(crs.ORIGIN_LAT, crs.ORIGIN_LON)
    c, s = (
        math.cos(math.radians(crs.GRID_ROT_DEG)),
        math.sin(math.radians(crs.GRID_ROT_DEG)),
    )
    # EPSG:5179 평면으로 동쪽 1000m: 위경도로 근사 이동 후 로컬 확인
    # (평면 오프셋을 직접 주는 epsg5179_to_local 사용)
    x_e, z_e = crs.epsg5179_to_local(ex0 + 1000.0, ny0)
    check(
        "grid_east_1000m",
        abs(x_e - 1000 * c) < 0.05 and abs(z_e - (-1000 * s)) < 0.05,
        f"=({x_e:.3f},{z_e:.3f}) 기대=({1000 * c:.3f},{-1000 * s:.3f})",
    )
    x_n, z_n = crs.epsg5179_to_local(ex0, ny0 + 1000.0)
    check(
        "grid_north_1000m",
        abs(x_n - (-1000 * s)) < 0.05 and abs(z_n - (-1000 * c)) < 0.05,
        f"=({x_n:.3f},{z_n:.3f}) 기대=({-1000 * s:.3f},{-1000 * c:.3f})",
    )
    # 남쪽 1000m = 북쪽 -1000m
    x_s, z_s = crs.epsg5179_to_local(ex0, ny0 - 1000.0)
    check(
        "grid_south_1000m",
        abs(x_s - 1000 * s) < 0.05 and abs(z_s - 1000 * c) < 0.05,
        f"=({x_s:.3f},{z_s:.3f})",
    )

    print("== 5. 스터드 변환 ==")
    check("spm_value", abs(crs.STUDS_PER_METER - 3.5714) < 1e-9)
    studs = crs.meters_to_studs(1.0)
    check("meter_to_stud", abs(studs - 3.5714) < 1e-9, f"={studs}")
    back = crs.studs_to_meters(studs)
    check("stud_roundtrip", abs(back - 1.0) < 1e-12, f"={back}")
    sx, sz = crs.local_m_to_studs(104.8, 4.7)
    check(
        "local_studs",
        abs(sx - 104.8 * 3.5714) < 1e-9 and abs(sz - 4.7 * 3.5714) < 1e-9,
        f"=({sx},{sz})",
    )

    print("== 6. 축 방향 정합 (+X=동, +Z=남) ==")
    # 동쪽으로 가면 x 증가
    lat1, lon1 = crs.local_to_geog(100, 0)
    lat0, lon0 = crs.local_to_geog(0, 0)
    check("east_is_x", lon1 > lon0, f"lon {lon0} → {lon1}")
    # 남쪽으로 가면 z 증가
    lat2, _ = crs.local_to_geog(0, 100)
    check("south_is_z", lat2 < lat0, f"lat {lat0} → {lat2}")

    print(
        f"\n최대 TM 왕복오차 = {worst * 1000:.6f} mm / 최대 로컬 왕복오차 = {worst_local * 1000:.6f} mm"
    )
    if FAILURES:
        print(f"\n{len(FAILURES)}건 실패:")
        for f in FAILURES:
            print(f"  - {f}")
        return 1
    print("\n모든 테스트 통과")
    return 0


if __name__ == "__main__":
    sys.exit(main())
