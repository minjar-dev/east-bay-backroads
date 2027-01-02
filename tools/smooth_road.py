"""Smooth a road centerline with a centripetal Catmull-Rom spline.

Step 0 of the M1 pipeline: load an OSM centerline GeoJSON, fit a
centripetal Catmull-Rom spline through it (clamped so the first and last
points are interpolated exactly), adaptively resample it with denser
stations in curves and uniform spacing on straights, smooth the elevation
profile, and save a smoothed GeoJSON.

Prints point count, smoothed length vs input length, elevation range.
Standard library only (no new dependencies, per AGENTS.md).
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

EARTH_RADIUS_M = 6_371_000.0
DEFAULT_SPACING_M = 5.0      # base station spacing along the spline (meters)
DEFAULT_ELEV_WINDOW_M = 100.0  # elevation smoothing window in meters (density-invariant)
MAX_VERTICAL_CURVATURE = 0.002  # 1/m; caps crest sharpness at speed (~500 m radius)
LENGTH_TOLERANCE = 0.02      # smoothed length must stay within 2% of input
CATMULL_ROM_ALPHA = 0.5      # centripetal parameterization exponent
CURVATURE_DENSIFY = 30.0     # curvature-based density multiplier scale
MIN_STATIONS_PER_SEGMENT = 2


def haversine(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """Great-circle distance between two (lat, lon) points in meters."""
    phi1 = math.radians(lat1)
    phi2 = math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dlambda = math.radians(lon2 - lon1)
    h = (math.sin(dphi / 2) ** 2
         + math.cos(phi1) * math.cos(phi2) * math.sin(dlambda / 2) ** 2)
    return 2 * EARTH_RADIUS_M * math.asin(math.sqrt(h))


def polyline_length_m(coords: list[tuple[float, float]]) -> float:
    """Total length of a (lon, lat) polyline in meters (haversine)."""
    return sum(
        haversine(a[1], a[0], b[1], b[0])
        for a, b in zip(coords, coords[1:])
    )


def centerline_length_m(points: list[tuple[float, float, float]]) -> float:
    """Total length of a 3-D (x, y, z) polyline in meters."""
    return sum(
        math.dist(a, b)
        for a, b in zip(points, points[1:])
    )


def equirectangular_project(
    lat: float, lon: float, elev: float,
    lat0: float, lon0: float
) -> tuple[float, float, float]:
    """Project (lat, lon, elev) into local meters relative to (lat0, lon0).

    Returns (x_east, y_up, z_north) matching build_road.py's convention.
    """
    lat0_rad = math.radians(lat0)
    x = math.radians(lon - lon0) * math.cos(lat0_rad) * EARTH_RADIUS_M
    y = elev
    z = math.radians(lat - lat0) * EARTH_RADIUS_M
    return x, y, z


def equirectangular_unproject(
    x: float, z: float,
    lat0: float, lon0: float
) -> tuple[float, float]:
    """Inverse of equirectangular_project: local (x, z) meters -> (lat, lon)."""
    lat0_rad = math.radians(lat0)
    lon = lon0 + math.degrees(x / (EARTH_RADIUS_M * math.cos(lat0_rad)))
    lat = lat0 + math.degrees(z / EARTH_RADIUS_M)
    return lat, lon


def chord_length_parameters(
    points: list[tuple[float, float, float]],
    alpha: float = CATMULL_ROM_ALPHA,
) -> list[float]:
    """Centripetal chord-length parameter t for each control point."""
    t = [0.0]
    for i in range(1, len(points)):
        dx = points[i][0] - points[i - 1][0]
        dy = points[i][1] - points[i - 1][1]
        dz = points[i][2] - points[i - 1][2]
        d = math.sqrt(dx * dx + dy * dy + dz * dz)
        t.append(t[-1] + d ** alpha)
    return t


def catmull_rom(
    points: list[tuple[float, float, float]],
    t: list[float],
    u: float,
) -> tuple[float, float, float]:
    """Point on the clamped centripetal Catmull-Rom spline at parameter u.

    u in [t[0], t[-1]]. Segments use clamped end controls so the spline
    interpolates the first and last points exactly.
    """
    n = len(points)
    if n < 2:
        return points[0]
    if n == 2 or u <= t[0]:
        return points[0]
    if u >= t[-1]:
        return points[-1]

    # Locate the segment [t[i], t[i+1]] containing u.
    i = 0
    while i < n - 1 and t[i + 1] < u:
        i += 1
    i = min(i, n - 2)
    seg_len = t[i + 1] - t[i]
    s = 0.0 if seg_len == 0.0 else (u - t[i]) / seg_len

    # Clamped control points: P_{-1} = P_0, P_{n} = P_{n-1}.
    p0 = points[max(i - 1, 0)]
    p1 = points[i]
    p2 = points[i + 1]
    p3 = points[min(i + 2, n - 1)]

    s2 = s * s
    s3 = s2 * s
    x = 0.5 * (
        2.0 * p1[0]
        + (-p0[0] + p2[0]) * s
        + (2.0 * p0[0] - 5.0 * p1[0] + 4.0 * p2[0] - p3[0]) * s2
        + (-p0[0] + 3.0 * p1[0] - 3.0 * p2[0] + p3[0]) * s3
    )
    y = 0.5 * (
        2.0 * p1[1]
        + (-p0[1] + p2[1]) * s
        + (2.0 * p0[1] - 5.0 * p1[1] + 4.0 * p2[1] - p3[1]) * s2
        + (-p0[1] + 3.0 * p1[1] - 3.0 * p2[1] + p3[1]) * s3
    )
    z = 0.5 * (
        2.0 * p1[2]
        + (-p0[2] + p2[2]) * s
        + (2.0 * p0[2] - 5.0 * p1[2] + 4.0 * p2[2] - p3[2]) * s2
        + (-p0[2] + 3.0 * p1[2] - 3.0 * p2[2] + p3[2]) * s3
    )
    return x, y, z


def _catmull_rom_derivatives(
    points: list[tuple[float, float, float]],
    t: list[float],
    i: int,
    s: float,
) -> tuple[tuple[float, float, float], tuple[float, float, float]]:
    """First and second derivative of the spline at segment i, local s."""
    n = len(points)
    p0 = points[max(i - 1, 0)]
    p1 = points[i]
    p2 = points[i + 1]
    p3 = points[min(i + 2, n - 1)]

    # Derivatives of the basis coefficients w.r.t. s.
    c1x = -p0[0] + p2[0]
    c2x = 2.0 * p0[0] - 5.0 * p1[0] + 4.0 * p2[0] - p3[0]
    c3x = -p0[0] + 3.0 * p1[0] - 3.0 * p2[0] + p3[0]
    c1y = -p0[1] + p2[1]
    c2y = 2.0 * p0[1] - 5.0 * p1[1] + 4.0 * p2[1] - p3[1]
    c3y = -p0[1] + 3.0 * p1[1] - 3.0 * p2[1] + p3[1]
    c1z = -p0[2] + p2[2]
    c2z = 2.0 * p0[2] - 5.0 * p1[2] + 4.0 * p2[2] - p3[2]
    c3z = -p0[2] + 3.0 * p1[2] - 3.0 * p2[2] + p3[2]

    dp = (
        0.5 * (c1x + 2.0 * c2x * s + 3.0 * c3x * s * s),
        0.5 * (c1y + 2.0 * c2y * s + 3.0 * c3y * s * s),
        0.5 * (c1z + 2.0 * c2z * s + 3.0 * c3z * s * s),
    )
    d2p = (
        0.5 * (2.0 * c2x + 6.0 * c3x * s),
        0.5 * (2.0 * c2y + 6.0 * c3y * s),
        0.5 * (2.0 * c2z + 6.0 * c3z * s),
    )
    return dp, d2p


def curvature(
    points: list[tuple[float, float, float]],
    t: list[float],
    u: float,
) -> float:
    """Horizontal curvature kappa = |x'z'' - z'x''| / |P'|^3 at parameter u.

    Curvature is computed in the XZ (horizontal) plane so vertical
    undulations do not drive station density.
    """
    n = len(points)
    if n < 3:
        return 0.0
    if u <= t[0]:
        i = 0
    elif u >= t[-1]:
        i = n - 2
    else:
        i = 0
        while i < n - 1 and t[i + 1] < u:
            i += 1
        i = min(i, n - 2)
    seg_len = t[i + 1] - t[i]
    s = 0.0 if seg_len == 0.0 else (u - t[i]) / seg_len
    dp, d2p = _catmull_rom_derivatives(points, t, i, s)
    # Cross product magnitude in XZ: |x' z'' - z' x''|.
    cross = abs(dp[0] * d2p[2] - dp[2] * d2p[0])
    speed = math.sqrt(dp[0] * dp[0] + dp[2] * dp[2])
    if speed <= 1e-9:
        return 0.0
    return cross / (speed ** 3)


def arc_length_samples(
    points: list[tuple[float, float, float]],
    t: list[float],
    samples_per_segment: int,
) -> list[tuple[float, float]]:
    """Return [(u, arc_length)] sampled along the spline."""
    out: list[tuple[float, float]] = [(t[0], 0.0)]
    total = 0.0
    for i in range(len(points) - 1):
        seg_len = t[i + 1] - t[i]
        if seg_len <= 0:
            continue
        prev = catmull_rom(points, t, t[i])
        for k in range(1, samples_per_segment + 1):
            u = t[i] + seg_len * k / samples_per_segment
            cur = catmull_rom(points, t, u)
            total += math.dist(prev, cur)
            out.append((u, total))
            prev = cur
    return out


def segment_arc_length(
    points: list[tuple[float, float, float]],
    t: list[float],
    i: int,
    samples: int = 16,
) -> float:
    """True arc length of spline segment i (between t[i] and t[i+1])."""
    a = t[i]
    b = t[i + 1]
    if b <= a:
        return 0.0
    total = 0.0
    prev = catmull_rom(points, t, a)
    for k in range(1, samples + 1):
        u = a + (b - a) * k / samples
        cur = catmull_rom(points, t, u)
        total += math.dist(prev, cur)
        prev = cur
    return total


def station_arc_lengths(
    stations: list[tuple[float, float, float]],
) -> list[float]:
    """Cumulative arc length of each station along the centerline (meters)."""
    lengths = [0.0]
    for i in range(1, len(stations)):
        lengths.append(lengths[-1] + math.dist(stations[i - 1], stations[i]))
    return lengths


def smooth_elevations(
    elevations: list[float], arc_lengths: list[float], window_m: float
) -> list[float]:
    """Centered moving average over a meter-based window; endpoints exact.

    The window is density-invariant: every station within half the window,
    measured along the centerline in meters, contributes equally, so the
    effective station count scales with local station density instead of
    with the arbitrary OSM node spacing.
    """
    if window_m <= 0:
        window_m = 1.0
    half = window_m / 2.0
    n = len(elevations)
    out: list[float] = []
    for i in range(n):
        if i == 0 or i == n - 1:
            out.append(elevations[i])
            continue
        center = arc_lengths[i]
        vals = [e for e, s in zip(elevations, arc_lengths) if abs(s - center) <= half]
        out.append(sum(vals) / len(vals))
    return out


def limit_vertical_curvature(
    elevations: list[float], arc_lengths: list[float], max_kappa: float, passes: int = 4
) -> list[float]:
    """Cap the vertical curvature |e''| so crests stay drivable at speed.

    Pulls any station whose second derivative exceeds max_kappa (1/m) back
    toward the linear interpolation of its neighbors. Iterates so the cap
    propagates along the profile. Endpoints are never moved, so the real
    route start and end elevations are preserved exactly.
    """
    elev = list(elevations)
    s = arc_lengths
    n = len(elev)
    for _ in range(passes):
        changed = False
        for i in range(1, n - 1):
            ds0 = s[i] - s[i - 1]
            ds1 = s[i + 1] - s[i]
            if ds0 <= 0.0 or ds1 <= 0.0:
                continue
            d2 = (
                2.0
                * ((elev[i + 1] - elev[i]) / ds1 - (elev[i] - elev[i - 1]) / ds0)
                / (ds0 + ds1)
            )
            if abs(d2) <= max_kappa:
                continue
            scale = max_kappa / abs(d2)
            target = (elev[i - 1] * ds1 + elev[i + 1] * ds0) / (ds0 + ds1)
            elev[i] = scale * elev[i] + (1.0 - scale) * target
            changed = True
        if not changed:
            break
    return elev


def smooth_centerline(
    points: list[tuple[float, float, float]],
    spacing_m: float = DEFAULT_SPACING_M,
    elev_window_m: float = DEFAULT_ELEV_WINDOW_M,
) -> tuple[list[tuple[float, float, float]], list[float]]:
    """Spline-smooth and adaptively resample a centerline.

    Returns (out_points, out_elevations) where out_points are 3-D (x, y, z)
    meter-space stations on the spline and out_elevations matches them.
    Endpoints and endpoint elevations are preserved exactly.
    """
    n = len(points)
    if n < 3:
        return list(points), [p[1] for p in points]

    t = chord_length_parameters(points)

    out_params: list[float] = [t[0]]
    for i in range(n - 1):
        seg_start = t[i]
        seg_end = t[i + 1]
        if seg_end <= seg_start:
            continue
        # Curvature at the segment midpoint drives local density.
        mid_u = 0.5 * (seg_start + seg_end)
        kappa = curvature(points, t, mid_u)
        density = 1.0 + min(4.0, kappa * CURVATURE_DENSIFY)
        spacing = spacing_m / density
        seg_len_m = segment_arc_length(points, t, i)
        count = max(MIN_STATIONS_PER_SEGMENT,
                    int(math.ceil(seg_len_m / spacing)))
        for k in range(1, count):
            out_params.append(seg_start + (seg_end - seg_start) * k / count)
        if seg_end > out_params[-1]:
            out_params.append(seg_end)

    # Build stations on the spline, then smooth and curvature-cap elevations.
    stations: list[tuple[float, float, float]] = [
        catmull_rom(points, t, u) for u in out_params
    ]
    raw_elevations = [p[1] for p in stations]
    arc_lengths = station_arc_lengths(stations)
    elevations = smooth_elevations(raw_elevations, arc_lengths, elev_window_m)
    elevations = limit_vertical_curvature(
        elevations, arc_lengths, MAX_VERTICAL_CURVATURE)
    stations = [(p[0], e, p[2]) for p, e in zip(stations, elevations)]
    return stations, elevations


def load_centerline(path: Path) -> tuple[
        list[tuple[float, float]], list[float], dict]:
    """Load centerline GeoJSON; return (coords (lon, lat), elevations, props)."""
    data = json.loads(path.read_text(encoding="utf-8"))
    if data.get("type") != "FeatureCollection" or not data.get("features"):
        raise ValueError("input must be a non-empty FeatureCollection")
    feat = data["features"][0]
    raw = feat["geometry"]["coordinates"]  # [[lon, lat], ...]
    coords = [(c[0], c[1]) for c in raw]
    props = feat.get("properties", {})
    elevations = props.get("elevation_m")
    if elevations is not None:
        elevations = [float(e) if e is not None else None for e in elevations]
    return coords, elevations, props


def build_feature(
    coords: list[tuple[float, float]],
    elevations: list[float],
    props: dict,
    original_length_km: float,
    smoothed_length_km: float,
) -> dict:
    """Build a GeoJSON FeatureCollection with the smoothed LineString."""
    out = dict(props)
    out.update({
        "source": "OpenStreetMap via Overpass API (smoothed)",
        "method": "catmull-rom",
        "original_length_km": round(original_length_km, 3),
        "smoothed_length_km": round(smoothed_length_km, 3),
        "length_delta_pct": round(
            (smoothed_length_km - original_length_km) / original_length_km * 100.0,
            3,
        ) if original_length_km else 0.0,
        "point_count": len(coords),
        "elevation_m": elevations,
        "attribution": "© OpenStreetMap contributors",
    })
    start = coords[0]
    end = coords[-1]
    out["start"] = {"lat": start[1], "lon": start[0]}
    out["end"] = {"lat": end[1], "lon": end[0]}
    return {
        "type": "FeatureCollection",
        "features": [{
            "type": "Feature",
            "geometry": {"type": "LineString",
                         "coordinates": [[lon, lat] for lon, lat in coords]},
            "properties": out,
        }],
    }


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Smooth a road centerline with a centripetal Catmull-Rom "
                    "spline, adaptively resampling with denser stations in "
                    "curves and a smoothed elevation profile.",
    )
    parser.add_argument(
        "--in", dest="input", default=str(Path("data/m1_centerline.geojson")),
        help="input centerline GeoJSON (default: data/m1_centerline.geojson)",
    )
    parser.add_argument(
        "--out", default=str(Path("data/m1_centerline.geojson")),
        help="output smoothed GeoJSON (default: data/m1_centerline.geojson, "
             "smooths in place)",
    )
    parser.add_argument(
        "--spacing-m", type=float, default=DEFAULT_SPACING_M,
        help="base station spacing in meters (default: 5.0)",
    )
    parser.add_argument(
        "--elev-window-m", type=float, default=DEFAULT_ELEV_WINDOW_M,
        help="elevation smoothing window in meters along the centerline "
        "(default: 100.0)",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)

    coords, elevations, props = load_centerline(Path(args.input))
    if len(coords) < 2:
        print("error: centerline needs at least two points", file=sys.stderr)
        return 1
    original_length_km = polyline_length_m(coords) / 1000.0

    # Project to local meters (origin at first point).
    lat0, lon0 = coords[0][1], coords[0][0]
    points: list[tuple[float, float, float]] = []
    for i, (lon, lat) in enumerate(coords):
        elev = elevations[i] if elevations and i < len(elevations) else 0.0
        if elev is None:
            elev = 0.0
        points.append(equirectangular_project(lat, lon, elev, lat0, lon0))

    stations, elevations = smooth_centerline(
        points, args.spacing_m, args.elev_window_m)

    # Convert stations back to (lon, lat).
    out_coords: list[tuple[float, float]] = []
    for x, y, z in stations:
        lat, lon = equirectangular_unproject(x, z, lat0, lon0)
        out_coords.append((lon, lat))

    smoothed_length_km = centerline_length_m(stations) / 1000.0
    valid_elevs = [e for e in elevations if e is not None]

    feature = build_feature(
        out_coords, elevations, props, original_length_km,
        smoothed_length_km)
    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(
        json.dumps(feature, indent=2) + "\n", encoding="utf-8")

    rel = abs(smoothed_length_km - original_length_km) / original_length_km \
        if original_length_km else 0.0
    print(f"points: {len(out_coords)}")
    print(f"original length: {original_length_km:.3f} km")
    print(f"smoothed length: {smoothed_length_km:.3f} km "
          f"({rel * 100.0:+.2f} %)")
    if valid_elevs:
        print(f"elevation: {min(valid_elevs):.1f} m to {max(valid_elevs):.1f} m")
    print(f"elevation window: {args.elev_window_m:.0f} m")
    print(f"max vertical curvature: {MAX_VERTICAL_CURVATURE:.4f} 1/m")
    if rel > LENGTH_TOLERANCE:
        print(f"warning: smoothed length deviates >2% from input length "
              f"({rel * 100.0:.2f} %)", file=sys.stderr)
    print(f"wrote {out_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
