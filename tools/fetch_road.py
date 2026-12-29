"""Fetch a road centerline from OpenStreetMap via the Overpass API.

Step 1c of the M1 pipeline: fetch ALL drivable ways in a bounding box, build a
node graph (snapping start/end to the nearest graph node), and run Dijkstra
shortest path between --start and --end. ``--names`` is an optional route
preference: matching ways get a cost discount so the route favors the named
road over parallel streets. Save GeoJSON to ``data/`` and print point count,
total length (km) and bounding box.

Standard library only (no new dependencies, per AGENTS.md).
"""

from __future__ import annotations

import argparse
import heapq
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
# George Miller Trail east of Port Costa) are excluded.
DRIVABLE_HIGHWAYS = {
    "motorway", "trunk", "primary", "secondary", "tertiary",
    "residential", "unclassified", "road", "service", "living_street",
}

# Cost multiplier applied to edges belonging to a way whose name matches
# ``--names``. < 1.0 makes the router prefer the named road.
DEFAULT_NAME_DISCOUNT = 0.5

# Reference length for the M1 sanity check (~7 mi / ~11 km).
REFERENCE_LENGTH_KM = 11.0

EARTH_RADIUS_M = 6_371_000.0


def _ssl_context() -> ssl.SSLContext:
    """SSL context preferring certifi's CA bundle when available."""
    ctx = ssl.create_default_context()
    try:
        import certifi  # type: ignore[import-not-found]
        ctx.load_verify_locations(cafile=certifi.where())
    except ImportError:
        pass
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


def matches_name(tags: dict[str, str], names: list[str]) -> bool:
    """True if the way's OSM name tag matches one of the given names.

    Case-insensitive exact match on the ``name`` tag.
    """
    if not names:
        return False
    name = tags.get("name", "").strip().lower()
    if not name:
        return False
    return any(name == n.strip().lower() for n in names)


def name_discount(tags: dict[str, str], names: list[str],
                  discount: float = DEFAULT_NAME_DISCOUNT) -> float:
    """Return the cost multiplier for a way: discounted if it matches a name."""
    return discount if matches_name(tags, names) else 1.0


def build_overpass_query(south: float, west: float, north: float, east: float) -> str:
    """Build an Overpass QL query for all drivable ways in a bounding box."""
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


def build_graph(
    nodes: dict[int, tuple[float, float]],
    ways: list[dict], names: list[str],
    discount: float = DEFAULT_NAME_DISCOUNT,
) -> dict[int, list[tuple[int, float]]]:
    """Build an undirected weighted adjacency list from OSM ways.

    Nodes are keyed by OSM node id (real intersections share node ids).
    Each way contributes an edge between consecutive nodes, weighted by the
    haversine length times the name discount.

    Returns adj mapping node id -> list of (neighbor_id, cost). Isolated
    nodes (no edges) are included with an empty list.
    """
    adj: dict[int, list[tuple[int, float]]] = {nid: [] for nid in nodes}
    for way in ways:
        tags = way.get("tags") or {}
        if tags.get("highway") not in DRIVABLE_HIGHWAYS:
            continue
        way_nodes = way.get("nodes", [])
        if len(way_nodes) < 2:
            continue
        way_discount = name_discount(tags, names, discount)
        for a, b in zip(way_nodes, way_nodes[1:]):
            if a not in nodes or b not in nodes:
                continue  # node not in this bbox's node set
            ca = nodes[a]
            cb = nodes[b]
            cost = haversine(ca[0], ca[1], cb[0], cb[1]) * way_discount
            adj[a].append((b, cost))
            adj[b].append((a, cost))
    return adj


def snap_point_to_graph(
    lat: float, lon: float,
    nodes: dict[int, tuple[float, float]],
    adj: dict[int, list[tuple[int, float]]],
    tolerance_m: float,
) -> tuple[int | None, float | None]:
    """Snap a (lat, lon) point to the nearest graph node within tolerance.

    Returns (node_id, dist_m) or (None, None) if no node is within tolerance.
    """
    best_id: int | None = None
    best_d: float | None = None
    for nid, (nlat, nlon) in nodes.items():
        if nid not in adj:
            continue  # isolated node, not part of any edge
        d = haversine(lat, lon, nlat, nlon)
        if d <= tolerance_m and (best_d is None or d < best_d):
            best_id = nid
            best_d = d
    return best_id, best_d


def dijkstra(
    start: int, end: int,
    adj: dict[int, list[tuple[int, float]]],
) -> tuple[list[int], float] | None:
    """Shortest path from start to end using Dijkstra.

    Returns (path_node_ids, total_cost) or None if unreachable.
    """
    if start == end:
        return [start], 0.0
    if start not in adj or end not in adj:
        return None

    dist: dict[int, float] = {start: 0.0}
    prev: dict[int, int] = {}
    heap: list[tuple[float, int]] = [(0.0, start)]
    visited: set[int] = set()

    while heap:
        d, u = heapq.heappop(heap)
        if u in visited:
            continue
        visited.add(u)
        if u == end:
            break
        for v, w in adj.get(u, []):
            nd = d + w
            if nd < dist.get(v, math.inf):
                dist[v] = nd
                prev[v] = u
                heapq.heappush(heap, (nd, v))

    if end not in dist:
        return None

    path: list[int] = []
    cur = end
    while True:
        path.append(cur)
        if cur == start:
            break
        cur = prev[cur]
    path.reverse()
    return path, dist[end]


def path_coords(
    path: list[int], nodes: dict[int, tuple[float, float]]
) -> list[tuple[float, float]]:
    """Convert a node-id path to (lat, lon) coords, deduping repeats."""
    coords: list[tuple[float, float]] = []
    for nid in path:
        c = nodes.get(nid)
        if c is None:
            continue
        if not coords or c != coords[-1]:
            coords.append(c)
    return coords


def build_feature(
    coords: list[tuple[float, float]],
    names: list[str],
    start: tuple[float, float],
    end: tuple[float, float],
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
                "start": {"lat": start[0], "lon": start[1]},
                "end": {"lat": end[0], "lon": end[1]},
                "source": "OpenStreetMap via Overpass API",
                "attribution": "© OpenStreetMap contributors",
                "length_km": round(length_km, 3),
                "point_count": len(coords),
                "bbox": bbox,
                "method": "dijkstra",
            },
        }],
    }


def parse_coord(text: str) -> tuple[float, float]:
    """Parse a 'lat,lon' string into (lat, lon)."""
    parts = [float(p) for p in text.split(",")]
    if len(parts) != 2:
        raise ValueError("coord must be lat,lon")
    return parts[0], parts[1]


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Fetch a road centerline from OpenStreetMap via Overpass "
                    "using graph routing (Dijkstra).",
    )
    parser.add_argument(
        "--bbox", required=True,
        help="min_lat,min_lon,max_lat,max_lon (Overpass south/west/north/east)",
    )
    parser.add_argument(
        "--start", required=True,
        help="start point as lat,lon (snapped to nearest graph node)",
    )
    parser.add_argument(
        "--end", required=True,
        help="end point as lat,lon (snapped to nearest graph node)",
    )
    parser.add_argument(
        "--names", default="",
        help="comma-separated preferred road name(s) (cost discount; optional)",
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
        help="max meters to snap start/end to a graph node (default: 20 m)",
    )
    parser.add_argument(
        "--name-discount", type=float, default=DEFAULT_NAME_DISCOUNT,
        help="cost multiplier for ways matching --names (default: 0.5; "
             "lower = stronger preference for the named road)",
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

    try:
        start = parse_coord(args.start)
        end = parse_coord(args.end)
    except ValueError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1

    names = [n.strip() for n in args.names.split(",") if n.strip()]

    try:
        elements = fetch_elements(args.overpass_url, south, west, north,
                                  east, args.timeout)
    except (urllib.error.URLError, urllib.error.HTTPError, OSError) as exc:
        print(f"error: Overpass request failed: {exc}", file=sys.stderr)
        return 1
    except (json.JSONDecodeError, KeyError, ValueError) as exc:
        print(f"error: bad Overpass response: {exc}", file=sys.stderr)
        return 1

    nodes, ways = split_elements(elements)
    if not ways:
        print("error: no drivable ways found in bbox", file=sys.stderr)
        return 1

    adj = build_graph(nodes, ways, names, args.name_discount)

    start_node, start_d = snap_point_to_graph(
        start[0], start[1], nodes, adj, args.snap_tolerance)
    end_node, end_d = snap_point_to_graph(
        end[0], end[1], nodes, adj, args.snap_tolerance)
    if start_node is None:
        print(f"error: start {start} is {start_d:.0f} m from the nearest "
              f"graph node (> {args.snap_tolerance} m tolerance)",
              file=sys.stderr)
        return 1
    if end_node is None:
        print(f"error: end {end} is {end_d:.0f} m from the nearest graph "
              f"node (> {args.snap_tolerance} m tolerance)", file=sys.stderr)
        return 1

    result = dijkstra(start_node, end_node, adj)
    if result is None:
        print(f"error: no drivable route from {start} (node {start_node}) "
              f"to {end} (node {end_node}) in graph", file=sys.stderr)
        return 1

    path, _cost = result
    coords = path_coords(path, nodes)
    if len(coords) < 2:
        print("error: resolved route has fewer than two points", file=sys.stderr)
        return 1

    bbox = bounding_box(coords)
    feature = build_feature(coords, names, start, end, bbox)

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(feature, indent=2) + "\n", encoding="utf-8")

    length_km = polyline_length_m(coords) / 1000.0
    print(f"points: {len(coords)}")
    print(f"length: {length_km:.3f} km")
    print(f"bbox: min_lat={bbox['min_lat']:.6f} min_lon={bbox['min_lon']:.6f} "
          f"max_lat={bbox['max_lat']:.6f} max_lon={bbox['max_lon']:.6f}")
    print(f"start node {start_node} ({start_d:.0f} m), "
          f"end node {end_node} ({end_d:.0f} m)")
    if abs(length_km - REFERENCE_LENGTH_KM) / REFERENCE_LENGTH_KM > 0.10:
        print(f"warning: length {length_km:.3f} km deviates >10% from the "
              f"~{REFERENCE_LENGTH_KM} km expectation; investigate",
              file=sys.stderr)
    print(f"wrote {out_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
