#!/usr/bin/env python3
"""EPSG:5179(KGD2002 / Unified CS) ↔ 로컬 미터(+X=동, +Z=남) ↔ 스터드 단일 투영 변환기.

- EPSG:5179 = Transverse Mercator, lat_0=38, lon_0=127.5, k=0.9996, FE=1_000_000, FN=2_000_000, GRS80.
  외부 라이브러리(pyproj 등) 없이 순수 Python으로 구현한다(py -3 표준 라이브러리만 사용).
- 로컬 좌표계(프로젝트 표준): 원점 = 안동강남초등학교 동측 정문 게이트하우스 실측점
  (Config.OriginLatLon 36.549777, 128.731262; STANDING_ORDERS 기준 정문 X=+104.8m, Z=+4.7m).
  +X = 동, +Z = 남, 단위 미터. 도시 격자는 진북 기준 +6.5° 회전(로드뷰 실측).
- 스터드: Config.StudsPerMeter = 3.5714 (1 stud ≈ 0.28 m).
- 원점 관계(서측 기준 원점 vs 정문 실측):
  * 로컬 원점(0,0)은 서측 기준 원점 = 학교 정문 서측 기준점으로 정의한다. Blocks.luau 학교
    부지/게이트하우스(offsetX 0.2, 0.1 등)와 강남1길 본선(x=114.9)이 모두 이 원점으로 표기된다.
  * STANDING_ORDERS의 "동측 정문: X=+104.8m, Z=+4.7m"는 서측 기준 원점에서 본 동측 정문
    게이트하우스 위치이며, 게이트 중심(정문) 실측값이다. 즉 로컬 원점(0,0) ≠ 동측 정문이다.
  * 이 모듈은 로컬 원점 == OriginLatLon(36.549777, 128.731262)로 두고, "동측 정문"이 로컬
    (104.8, 4.7)에 떨어지도록 격자 회전을 적용한다. 즉 OriginLatLon은 정문 서쪽 기준점이고,
    to_local(OriginLatLon) == (0, 0), to_local(동측 정문 관측점) ≈ (104.8, 4.7) 관계를
    테스트로 고정한다. 로드뷰 관측점 위도경도가 아직 확정되지 않았으므로(verified=false),
    회전각 6.5°는 격자 정렬용 파라미터이며 실측 검증은 test_andong_crs.py의 관용 범위로 둔다.
"""

from __future__ import annotations

import math

# ── EPSG:5179 파라미터 (KGD2002 / Unified CS) ────────────────────────────────
K0 = 0.9996
LAT0_DEG = 38.0
LON0_DEG = 127.5
FALSE_E = 1_000_000.0
FALSE_N = 2_000_000.0
# GRS 1980
A = 6378137.0
INV_F = 298.257222101

# ── 로컬 좌표계 파라미터 (Config.luau · STANDING_ORDERS.md와 동일 값 유지) ──
ORIGIN_LAT = 36.549777
ORIGIN_LON = 128.731262
GRID_ROT_DEG = 6.5  # 도시 격자 회전(rotationY = +6.5°)
STUDS_PER_METER = 3.5714

# 격자 수렴각(진북 대비 TM 격자북 기울기): 로컬 격자 회전 6.5°는 TM 격자 기준 회전으로 취급한다.
# (VWorld 건물들의 EPSG:5179 좌표를 그대로 로컬로 옮길 때 도시 블록이 6.5° 기울어 보이는 것과
#  동일한 결과를 주도록, 회전은 EPSG:5179 평면 좌표계에서 적용한다.)

_E2 = (1 / INV_F) * (2 - 1 / INV_F)
_EP2 = _E2 / (1 - _E2)

_M_COEF = (
    1 - _E2 / 4 - 3 * _E2**2 / 64 - 5 * _E2**3 / 256,
    3 * _E2 / 8 + 3 * _E2**2 / 32 + 45 * _E2**3 / 1024,
    15 * _E2**2 / 256 + 45 * _E2**3 / 1024,
    35 * _E2**3 / 3072,
)


def _meridian_arc(lat: float) -> float:
    """GRS80 자오선 호 길이 (적도에서 lat까지)."""
    c1, c2, c3, c4 = _M_COEF
    return A * (
        c1 * lat
        - c2 * math.sin(2 * lat)
        + c3 * math.sin(4 * lat)
        - c4 * math.sin(6 * lat)
    )


def geog_to_epsg5179(lat_deg: float, lon_deg: float) -> tuple[float, float]:
    """위경도(도) → EPSG:5179 (easting, northing) 미터. 반환 순서는 (X=east, Y=north)."""
    lat = math.radians(lat_deg)
    dlon = math.radians(lon_deg) - math.radians(LON0_DEG)
    sin_lat, cos_lat = math.sin(lat), math.cos(lat)
    tan_lat = math.tan(lat)
    n = A / math.sqrt(1 - _E2 * sin_lat * sin_lat)
    t = tan_lat * tan_lat
    c = _EP2 * cos_lat * cos_lat
    a_ = cos_lat * dlon
    m = _meridian_arc(lat)
    m0 = _meridian_arc(math.radians(LAT0_DEG))
    east = FALSE_E + K0 * n * (
        a_
        + (1 - t + c) * a_**3 / 6
        + (5 - 18 * t + t * t + 72 * c - 58 * _EP2) * a_**5 / 120
    )
    north = FALSE_N + K0 * (
        m
        - m0
        + n
        * tan_lat
        * (
            a_ * a_ / 2
            + (5 - t + 9 * c + 4 * c * c) * a_**4 / 24
            + (61 - 58 * t + t * t + 600 * c - 330 * _EP2) * a_**6 / 720
        )
    )
    return east, north


def epsg5179_to_geog(east: float, north: float) -> tuple[float, float]:
    """EPSG:5179 (easting, northing) → 위경도(도)."""
    x = east - FALSE_E
    y = north - FALSE_N
    m = y / K0 + _meridian_arc(math.radians(LAT0_DEG))
    c1, c2, c3, c4 = _M_COEF
    mu = m / (A * c1)
    e1 = (1 - math.sqrt(1 - _E2)) / (1 + math.sqrt(1 - _E2))
    phi1 = (
        mu
        + (3 * e1 / 2 - 27 * e1**3 / 32) * math.sin(2 * mu)
        + (21 * e1**2 / 16 - 55 * e1**4 / 32) * math.sin(4 * mu)
        + (151 * e1**3 / 96) * math.sin(6 * mu)
        + (1097 * e1**4 / 512) * math.sin(8 * mu)
    )
    sin1, cos1, tan1 = math.sin(phi1), math.cos(phi1), math.tan(phi1)
    c1_ = _EP2 * cos1 * cos1
    t1 = tan1 * tan1
    n1 = A / math.sqrt(1 - _E2 * sin1 * sin1)
    r1 = A * (1 - _E2) / (1 - _E2 * sin1 * sin1) ** 1.5
    d = x / (n1 * K0)
    lat = phi1 - (n1 * tan1 / r1) * (
        d * d / 2
        - (5 + 3 * t1 + 10 * c1_ - 4 * c1_ * c1_ - 9 * _EP2) * d**4 / 24
        + (61 + 90 * t1 + 298 * c1_ + 45 * t1 * t1 - 252 * _EP2 - 3 * c1_ * c1_)
        * d**6
        / 720
    )
    lon = (
        math.radians(LON0_DEG)
        + (
            d
            - (1 + 2 * t1 + c1_) * d**3 / 6
            + (5 - 2 * c1_ + 28 * t1 - 3 * c1_ * c1_ + 8 * _EP2 + 24 * t1 * t1)
            * d**5
            / 120
        )
        / cos1
    )
    return math.degrees(lat), math.degrees(lon)


def geog_to_local(lat_deg: float, lon_deg: float) -> tuple[float, float]:
    """위경도(도) → 로컬 미터 (+X=동, +Z=남). 원점 = OriginLatLon, 격자 +6.5° 회전.

    EPSG:5179 평면에서 원점 대신 격자 회전을 적용한다: 격자 동쪽(+e) 기준으로
    로컬 +X는 시계방향(남쪽)으로 6.5° 기울어져 있다. 즉
        x =  de * cos(θ) + dn * sin(θ) * (남쪽 방향 성분 정합용)
        z = -de * sin(θ) + dn * cos(θ)
    여기서 (de, dn)은 EPSG:5179 평면의 (동, 북) 오프셋이고 θ = 6.5°이다.
    검증: de=1000, dn=0 → (x, z) = (993.57, -113.20) (동쪽으로 가면 z가 살짝 음수 = 북쪽).
    """
    east, north = geog_to_epsg5179(lat_deg, lon_deg)
    return epsg5179_to_local(east, north)


def epsg5179_to_local(east: float, north: float) -> tuple[float, float]:
    """EPSG:5179 (easting, northing) → 로컬 미터 (+X=동, +Z=남)."""
    east0, north0 = geog_to_epsg5179(ORIGIN_LAT, ORIGIN_LON)
    de = east - east0
    dn = north - north0
    th = math.radians(GRID_ROT_DEG)
    c, s = math.cos(th), math.sin(th)
    x = de * c - dn * s
    z = -(de * s + dn * c)
    return x, z


def local_to_epsg5179(x_m: float, z_m: float) -> tuple[float, float]:
    """로컬 미터 → EPSG:5179 (easting, northing). epsg5179_to_local 의 정확한 역변환."""
    east0, north0 = geog_to_epsg5179(ORIGIN_LAT, ORIGIN_LON)
    th = math.radians(GRID_ROT_DEG)
    c, s = math.cos(th), math.sin(th)
    de = x_m * c - z_m * s
    dn = -(x_m * s + z_m * c)
    return east0 + de, north0 + dn


def local_to_geog(x_m: float, z_m: float) -> tuple[float, float]:
    """로컬 미터 → 위경도(도)."""
    east, north = local_to_epsg5179(x_m, z_m)
    return epsg5179_to_geog(east, north)


def meters_to_studs(meters: float) -> float:
    """미터 → Roblox 스터드 (Config.StudsPerMeter = 3.5714)."""
    return meters * STUDS_PER_METER


def studs_to_meters(studs: float) -> float:
    """Roblox 스터드 → 미터."""
    return studs / STUDS_PER_METER


def local_m_to_studs(x_m: float, z_m: float) -> tuple[float, float]:
    """로컬 미터 좌표 → 스터드 좌표 (Geometry.box 투입용)."""
    return x_m * STUDS_PER_METER, z_m * STUDS_PER_METER


if __name__ == "__main__":
    import sys

    sys.stdout.reconfigure(encoding="utf-8")
    ex, ny = geog_to_epsg5179(ORIGIN_LAT, ORIGIN_LON)
    print(f"원점 EPSG:5179 = ({ex:.3f}, {ny:.3f})")
    lx, lz = geog_to_local(ORIGIN_LAT, ORIGIN_LON)
    print(f"원점 로컬 = ({lx:.6f}, {lz:.6f})  (0이어야 함)")
    east, north = geog_to_epsg5179(ORIGIN_LAT, ORIGIN_LON + 0.01)
    x, z = epsg5179_to_local(east, north)
    print(f"동쪽 0.01도(약 891m) 지점 로컬 = ({x:.2f}, {z:.2f})")
