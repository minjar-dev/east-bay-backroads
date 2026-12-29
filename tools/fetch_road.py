"""Fetch a road centerline from OpenStreetMap via the Overpass API.

Step 1 of the M1 pipeline: given road names + a bounding box, query Overpass
for drivable ways, stitch them into one ordered centerline, save GeoJSON to
``data/``, and print point count, total length (km) and bounding box.

Standard library only (no new dependencies, per AGENTS.md).
"""

from __future__ import annotations

import argparse
import json
import math
import ssl
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

DEFAULT_OVERPASS_URL = "https://overpass-api.de/api/interpreter"
DEFAULT_OUT = Path("data/road_centerline.geojson")

# OSM highway tags considered drivable. Trails/paths (including the closed
# George Miller Trail east of Port Costa) are excluded so they can never be
# stitched into the centerline.
DRIVABLE_HIGHWAYS = {
    "motorway", "trunk", "primary", "secondary", "tertiary",
    "residential", "unclassified", "road", "service", "living_street",
}

EARTH_RADIUS_M = 6_371_000.0


def _ssl_context() -> ssl.SSLContext:
    """SSL context preferring certifi's CA bundle when available.

    certifi is already vendored with this Python; falling back to the default
    context keeps the script stdlib-only on machines without it.
    """
    ctx = ssl.create_default_context()
    try:
        import certifi  # type: ignore[import-not-found]
    except ImportError:
        return ctx
    ctx.load_verify_locations(cafile=certifi.where())
    return ctx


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
    """Total length of a (lat, lon) polyline in meters."""
    return sum(
        haversine(a[0], a[1], b[0], b[1])
        for a, b in zip(coords, coords[1:])
    )


def bounding_box(coords: list[tuple[float, float]]) -> dict[str, float]:
    """Return min/max lat/lon bounding box of a list of (lat, lon) points."""
    lats = [c[0] for c in coords]
    lons = [c[1] for c in coords]
    return {
        "min_lat": min(lats),
        "min_lon": min(lons),
        "max_lat": max(lats),
        "max_lon": max(lons),
    }


def is_drivable(tags: dict[str, str]) -> bool:
    """True if the OSM way's highway tag denotes a drivable road."""
    return tags.get("highway") in DRIVABLE_HIGHWAYS


def matches_name(tags: dict[str, str], names: list[str]) -> bool:
    """True if the way's OSM name tag matches one of the given names.

    Case-insensitive exact match on the ``name`` tag.
    """
    name = tags.get("name", "").strip().lower()
    if not name:
        return False
    return any(name == n.strip().lower() for n in names)


def build_overpass_query(south: float, west: float, north: float, east: float) -> str:
    """Build an Overpass QL query for drivable ways in a bounding box."""
    return (
        "[out:json][timeout:60];\n"
        f'way["highway"]({south},{west},{north},{east});\n'
        "(._;>;);\n"
        "out;"
    )


def fetch_elements(
    url: str, south: float, west: float, north: float, east: float,
    timeout: int = 60,
) -> list[dict]:
    """POST an Overpass query and return the raw elements list."""
    query = build_overpass_query(south, west, north, east)
    body = urllib.parse.urlencode({"data": query}).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=body,
        headers={
            "User-Agent": "EastBayBackroads/1.0 (fetch_road.py)",
            "Content-Type": "application/x-www-form-urlencoded",
        },
        method="POST",
    )
    with urllib.request.urlopen(
        req, timeout=timeout, context=_ssl_context()
    ) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    return data.get("elements", [])


def split_elements(
    elements: list[dict],
) -> tuple[dict[int, tuple[float, float]], list[dict]]:
    """Separate Overpass elements into node coordinates and ways."""
    nodes: dict[int, tuple[float, float]] = {}
    ways: list[dict] = []
    for el in elements:
        el_type = el.get("type")
        if el_type == "node":
            nodes[el["id"]] = (el["lat"], el["lon"])
        elif el_type == "way":
            ways.append(el)
    return nodes, ways


def way_coords(
    way: dict, nodes: dict[int, tuple[float, float]]
) -> list[tuple[float, float]] | None:
    """Resolve a way's node ids to (lat, lon) coords, or None if incomplete."""
    coords: list[tuple[float, float]] = []
    for nid in way.get("nodes", []):
        if nid not in nodes:
            return None
        coords.append(nodes[nid])
    return coords if len(coords) >= 2 else None


def candidate_ways(
    elements: list[dict], names: list[str]
) -> tuple[dict[int, tuple[float, float]], list[list[tuple[float, float]]]]:
    """Return (nodes, list of coordinate polylines) for drivable named ways."""
    nodes, ways = split_elements(elements)
    out: list[list[tuple[float, float]]] = []
    for way in ways:
        tags = way.get("tags") or {}
        if not is_drivable(tags):
            continue
        if not matches_name(tags, names):
            continue
        coords = way_coords(way, nodes)
        if coords:
            out.append(coords)
    return nodes, out


def dist_m(a: tuple[float, float], b: tuple[float, float]) -> float:
    """Haversine distance between two (lat, lon) points in meters."""
    return haversine(a[0], a[1], b[0], b[1])


def _join(
    first: list[tuple[float, float]],
    second: list[tuple[float, float]],
) -> list[tuple[float, float]]:
    """Connect ``first``'s end to ``second``'s start.

    Shared join nodes are deduplicated; otherwise a straight segment bridges
    the gap between the two endpoints.
    """
    if first[-1] == second[0]:
        return first + second[1:]
    return first + second


def _try_merge(
    a: list[tuple[float, float]], b: list[tuple[float, float]]
) -> list[tuple[float, float]] | None:
    """Merge two polylines at an exactly shared endpoint, reversing if needed.

    Returns the merged polyline with the shared join node deduplicated, or
    None if they don't share an endpoint.
    """
    if a[-1] == b[0]:
        return a + b[1:]
    if b[-1] == a[0]:
        return b + a[1:]
    if a[0] == b[0]:
        return list(reversed(a)) + b[1:]
    if a[-1] == b[-1]:
        return a + list(reversed(b))[1:]
    return None


def _snap_pair(
    a: list[tuple[float, float]],
    b: list[tuple[float, float]],
    tolerance_m: float,
) -> tuple[float, list[tuple[float, float]]] | None:
    """Return (distance, merged) for the closest joinable endpoint pair.

    Considers all four endpoint orientations, reversing either polyline as
    needed. Returns None if no endpoints are within ``tolerance_m``.
    """
    candidates = [
        (dist_m(a[-1], b[0]), lambda: _join(a, b)),
        (dist_m(b[-1], a[0]), lambda: _join(b, a)),
        (dist_m(a[0], b[0]), lambda: _join(list(reversed(a)), b)),
        (dist_m(a[-1], b[-1]), lambda: _join(a, list(reversed(b)))),
    ]
    best = None
    for d, merge_fn in candidates:
        if d <= tolerance_m and (best is None or d < best[0]):
            best = (d, merge_fn())
    return best


def stitch_ways(
    way_coords_list: list[list[tuple[float, float]]],
) -> list[list[tuple[float, float]]]:
    """Stitch polylines into chains by exactly shared endpoints.

    Join nodes shared by two ways appear only once in the resulting chain.
    """
    chains = [list(c) for c in way_coords_list]
    changed = True
    while changed:
        changed = False
        i = 0
        while i < len(chains):
            j = i + 1
            merged = False
            while j < len(chains):
                m = _try_merge(chains[i], chains[j])
                if m is not None:
                    chains[i] = m
                    del chains[j]
                    changed = True
                    merged = True
                    break
                j += 1
            if not merged:
                i += 1
    return chains


def snap_stitch(
    chains: list[list[tuple[float, float]]],
    tolerance_m: float = 20.0,
) -> tuple[list[list[tuple[float, float]]], int]:
    """Bridge chains whose endpoints are within ``tolerance_m``.

    OSM ways for a single road often do not share exact node ids at
    junctions, leaving several connected components. Greedily bridges the
    closest endpoint pair (inserting a straight segment for the gap) until one
    chain remains or no endpoints are within tolerance.

    Returns (chains, bridges_made).
    """
    chains = [list(c) for c in chains]
    bridges = 0
    while len(chains) > 1:
        best = None  # (distance, i, j, merged)
        for i in range(len(chains)):
            for j in range(i + 1, len(chains)):
                result = _snap_pair(chains[i], chains[j], tolerance_m)
                if result is not None:
                    d, merged = result
                    if best is None or d < best[0]:
                        best = (d, i, j, merged)
        if best is None:
            break
        _, i, j, merged = best
        chains[i] = merged
        del chains[j]
        bridges += 1
    return chains, bridges


def choose_longest(
    chains: list[list[tuple[float, float]]],
) -> tuple[list[tuple[float, float]], list[list[tuple[float, float]]]]:
    """Return the longest chain (by length, then point count) and the rest."""
    if not chains:
        return [], []
    best = max(chains, key=lambda c: (polyline_length_m(c), len(c)))
    leftovers = [c for c in chains if c is not best]
    return best, leftovers


def build_feature(
    coords: list[tuple[float, float]],
    names: list[str],
    bbox: dict[str, float],
) -> dict:
    """Build a GeoJSON FeatureCollection with one LineString centerline."""
    length_km = polyline_length_m(coords) / 1000.0
    geojson_coords = [[lon, lat] for lat, lon in coords]
    return {
        "type": "FeatureCollection",
        "features": [{
            "type": "Feature",
            "geometry": {"type": "LineString", "coordinates": geojson_coords},
            "properties": {
                "roads": names,
                "source": "OpenStreetMap via Overpass API",
                "attribution": "© OpenStreetMap contributors",
                "length_km": round(length_km, 3),
                "point_count": len(coords),
                "bbox": bbox,
            },
        }],
    }


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Fetch a road centerline from OpenStreetMap via Overpass.",
    )
    parser.add_argument(
        "--bbox", required=True,
        help="min_lat,min_lon,max_lat,max_lon (Overpass south/west/north/east)",
    )
    parser.add_argument(
        "--names", required=True,
        help="comma-separated road name(s) to match (OSM name tag)",
    )
    parser.add_argument(
        "--out", default=str(DEFAULT_OUT),
        help="output GeoJSON path (default: data/road_centerline.geojson)",
    )
    parser.add_argument(
        "--overpass-url", default=DEFAULT_OVERPASS_URL,
        help="Overpass API endpoint (default: public overpass-api.de)",
    )
    parser.add_argument(
        "--timeout", type=int, default=60,
        help="Overpass request timeout in seconds (default: 60)",
    )
    parser.add_argument(
        "--snap-tolerance", type=float, default=20.0,
        help="max meters between chain endpoints to bridge a junction gap "
             "(default: 20 m)",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)

    try:
        parts = [float(p) for p in args.bbox.split(",")]
    except ValueError:
        print("error: --bbox must be min_lat,min_lon,max_lat,max_lon",
              file=sys.stderr)
        return 1
    if len(parts) != 4:
        print("error: --bbox must have four comma-separated values",
              file=sys.stderr)
        return 1
    south, west, north, east = parts

    names = [n.strip() for n in args.names.split(",") if n.strip()]
    if not names:
        print("error: --names must list at least one road", file=sys.stderr)
        return 1

    try:
        elements = fetch_elements(args.overpass_url, south, west, north,
                                  east, args.timeout)
    except (urllib.error.URLError, urllib.error.HTTPError, OSError) as exc:
        print(f"error: Overpass request failed: {exc}", file=sys.stderr)
        return 1
    except (json.JSONDecodeError, KeyError, ValueError) as exc:
        print(f"error: bad Overpass response: {exc}", file=sys.stderr)
        return 1

    _, way_coords_list = candidate_ways(elements, names)
    if not way_coords_list:
        print("error: no drivable ways matching the given road names in bbox",
              file=sys.stderr)
        return 1

    chains = stitch_ways(way_coords_list)
    chains, bridges = snap_stitch(chains, args.snap_tolerance)
    if bridges:
        print(f"info: bridged {bridges} junction gap(s) within "
              f"{args.snap_tolerance} m", file=sys.stderr)
    centerline, leftovers = choose_longest(chains)
    if leftovers:
        print(f"warning: {len(leftovers)} chain(s) not stitched into the "
              f"centerline; verify the join point (e.g. Port Costa)",
              file=sys.stderr)

    bbox = bounding_box(centerline)
    feature = build_feature(centerline, names, bbox)

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(feature, indent=2) + "\n", encoding="utf-8")

    length_km = polyline_length_m(centerline) / 1000.0
    print(f"points: {len(centerline)}")
    print(f"length: {length_km:.3f} km")
    print(f"bbox: min_lat={bbox['min_lat']:.6f} min_lon={bbox['min_lon']:.6f} "
          f"max_lat={bbox['max_lat']:.6f} max_lon={bbox['max_lon']:.6f}")
    print(f"wrote {out_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
