"""Build a flat 7 m ribbon mesh from an elevated centerline.

Step 3 of the M1 pipeline: load an enriched centerline GeoJSON, project it
into local meters (equirectangular, origin at first point, origin lat/lon
stored in road metadata), extrude a constant-width flat ribbon (no banking),
and export as glTF 2.0 (.gltf + .bin) for Godot 4 plus a road metadata JSON.

Prints vertex count, triangle count, and mesh centerline length; the length
must match the input GeoJSON's length_km within 2%.

Standard library only (no new dependencies, per AGENTS.md).
"""

from __future__ import annotations

import argparse
import json
import math
import struct
import sys
from pathlib import Path

EARTH_RADIUS_M = 6_371_000.0
WIDTH_DEFAULT = 7.0
LENGTH_TOLERANCE = 0.02  # 2%


def haversine(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """Great-circle distance between two (lat, lon) points in meters."""
    phi1 = math.radians(lat1)
    phi2 = math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dlambda = math.radians(lon2 - lon1)
    h = (math.sin(dphi / 2) ** 2
         + math.cos(phi1) * math.cos(phi2) * math.sin(dlambda / 2) ** 2)
    return 2 * EARTH_RADIUS_M * math.asin(math.sqrt(h))


def centerline_length_m(
    coords: list[tuple[float, float]]
) -> float:
    """Total length of a (lon, lat) polyline in meters (haversine)."""
    return sum(
        haversine(a[1], a[0], b[1], b[0])
        for a, b in zip(coords, coords[1:])
    )


def equirectangular_project(
    lat: float, lon: float, elev: float,
    lat0: float, lon0: float
) -> tuple[float, float, float]:
    """Project (lat, lon, elev) into local meters relative to (lat0, lon0).

    Returns (x_east, z_north, y_up) where x/z are equirectangular meters and
    y is elevation in meters (absolute).
    """
    lat0_rad = math.radians(lat0)
    x = math.radians(lon - lon0) * math.cos(lat0_rad) * EARTH_RADIUS_M
    y = elev
    z = math.radians(lat - lat0) * EARTH_RADIUS_M
    return x, y, z


def ribbon_geometry(
    coords: list[tuple[float, float]],
    elevations: list[float] | None,
    lat0: float,
    lon0: float,
    width: float = WIDTH_DEFAULT,
) -> tuple[list[float], list[int], list[float], list[float]]:
    """Build a flat constant-width ribbon from a (lon, lat) centerline.

    Returns (positions, indices, uvs, normals):
      - positions: flat [x, y, z]... per vertex (y = elevation)
      - indices: flat uint16 triangle index list (2 triangles per segment)
      - uvs: flat [u, v]... ; u along-track 0->1, v = 0 left / 1 right
      - normals: flat [0, 1, 0]... (flat ribbon, no banking)

    Vertex 2*i is the left edge, 2*i+1 the right edge, both at the center
    point's elevation. Horizontal normal is perpendicular to the segment
    tangent in the XZ plane.
    """
    n = len(coords)
    if n < 2:
        return [], [], [], []

    # Project all points to local meters.
    centers: list[tuple[float, float, float]] = []
    for i, (lon, lat) in enumerate(coords):
        elev = elevations[i] if elevations and i < len(elevations) else 0.0
        centers.append(equirectangular_project(lat, lon, elev, lat0, lon0))

    # Segment tangents (normalized in XZ plane). Ends use the nearest segment.
    tangents: list[tuple[float, float]] = []
    for i in range(n):
        if i == 0:
            tx, tz = centers[1][0] - centers[0][0], centers[1][2] - centers[0][2]
        elif i == n - 1:
            tx, tz = centers[n - 1][0] - centers[n - 2][0], centers[n - 1][2] - centers[n - 2][2]
        else:
            tx, tz = centers[i + 1][0] - centers[i - 1][0], centers[i + 1][2] - centers[i - 1][2]
        mag = math.hypot(tx, tz)
        if mag > 0:
            tangents.append((tx / mag, tz / mag))
        else:
            tangents.append((1.0, 0.0))

    half = width / 2.0
    positions: list[float] = []
    uvs: list[float] = []
    normals: list[float] = []
    for i in range(n):
        cx, cy, cz = centers[i]
        tx, tz = tangents[i]
        # Horizontal normal perpendicular to tangent (rotate -90 deg in XZ).
        nx, nz = -tz, tx
        left = (cx + nx * half, cy, cz + nz * half)
        right = (cx - nx * half, cy, cz - nz * half)
        positions.extend(left)
        positions.extend(right)
        # Along-track fraction.
        u = i / (n - 1)
        uvs.extend([u, 0.0])  # left
        uvs.extend([u, 1.0])  # right
        normals.extend([0.0, 1.0, 0.0])
        normals.extend([0.0, 1.0, 0.0])

    # Two triangles per segment, winding so the +Y face is visible.
    indices: list[int] = []
    for i in range(n - 1):
        a = 2 * i       # left_i
        b = 2 * i + 1   # right_i
        c = 2 * (i + 1) # left_{i+1}
        d = 2 * (i + 1) + 1  # right_{i+1}
        indices.extend([a, c, b])
        indices.extend([b, c, d])

    return positions, indices, uvs, normals


def build_gltf(
    coords: list[tuple[float, float]],
    elevations: list[float] | None,
    lat0: float,
    lon0: float,
    width: float = WIDTH_DEFAULT,
    length_km: float | None = None,
) -> tuple[dict, dict]:
    """Build glTF 2.0 (.gltf + .bin) ribbon and road metadata.

    Returns (gltf_json, meta_dict). The caller writes .gltf, .bin, and the
    meta JSON separately.
    """
    positions, indices, uvs, normals = ribbon_geometry(
        coords, elevations, lat0, lon0, width)
    n = len(coords)
    vertex_count = len(positions) // 3
    triangle_count = len(indices) // 3

    # Pack binary buffers (little-endian, interleaved not required).
    pos_bytes = struct.pack("<" + "f" * len(positions), *positions)
    norm_bytes = struct.pack("<" + "f" * len(normals), *normals)
    uv_bytes = struct.pack("<" + "f" * len(uvs), *uvs)
    idx_bytes = struct.pack("<" + "H" * len(indices), *indices)

    buffer = pos_bytes + norm_bytes + uv_bytes + idx_bytes
    offsets = {}
    off = 0
    for name, data in (("POSITION", pos_bytes), ("NORMAL", norm_bytes),
                       ("TEXCOORD_0", uv_bytes), ("INDICES", idx_bytes)):
        offsets[name] = off
        off += len(data)

    xs = positions[0::3]
    ys = positions[1::3]
    zs = positions[2::3]
    gltf = {
        "asset": {
            "version": "2.0",
            "generator": "east-bay-backroads build_road.py",
        },
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": "road_ribbon"}],
        "meshes": [{
            "name": "road_ribbon",
            "primitives": [{
                "attributes": {
                    "POSITION": 0,
                    "NORMAL": 1,
                    "TEXCOORD_0": 2,
                },
                "indices": 3,
                "mode": 4,  # TRIANGLES
            }],
        }],
        "accessors": [
            {"bufferView": 0, "byteOffset": offsets["POSITION"],
             "componentType": 5126, "count": vertex_count,
             "type": "VEC3", "max": [max(xs), max(ys), max(zs)],
             "min": [min(xs), min(ys), min(zs)]},
            {"bufferView": 1, "byteOffset": offsets["NORMAL"],
             "componentType": 5126, "count": vertex_count, "type": "VEC3"},
            {"bufferView": 2, "byteOffset": offsets["TEXCOORD_0"],
             "componentType": 5126, "count": vertex_count, "type": "VEC2"},
            {"bufferView": 3, "byteOffset": offsets["INDICES"],
             "componentType": 5123, "count": len(indices), "type": "SCALAR"},
        ],
        "bufferViews": [
            {"buffer": 0, "byteOffset": offsets["POSITION"],
             "byteLength": len(positions) * 4, "target": 34962},
            {"buffer": 0, "byteOffset": offsets["NORMAL"],
             "byteLength": len(normals) * 4, "target": 34962},
            {"buffer": 0, "byteOffset": offsets["TEXCOORD_0"],
             "byteLength": len(uvs) * 4, "target": 34962},
            {"buffer": 0, "byteOffset": offsets["INDICES"],
             "byteLength": len(indices) * 2, "target": 34963},
        ],
        "buffers": [{"byteLength": len(buffer), "uri": "road.bin"}],
    }

    # Length check vs input GeoJSON.
    mesh_length_km = centerline_length_m(coords) / 1000.0
    length_ok = True
    if length_km is not None and length_km > 0:
        rel = abs(mesh_length_km - length_km) / length_km
        length_ok = rel <= LENGTH_TOLERANCE

    meta = {
        "origin_lat": lat0,
        "origin_lon": lon0,
        "width_m": width,
        "point_count": n,
        "vertex_count": vertex_count,
        "triangle_count": triangle_count,
        "length_km": round(mesh_length_km, 3),
        "input_length_km": length_km,
        "length_within_2pct": length_ok,
        "elevation_source": "AWS skadi SRTM",
    }
    return gltf, meta


def load_centerline(path: Path) -> tuple[
        list[tuple[float, float]], list[float] | None, float | None]:
    """Load centerline GeoJSON; return (coords (lon,lat), elevations, length_km)."""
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
    length_km = props.get("length_km")
    if length_km is not None:
        length_km = float(length_km)
    return coords, elevations, length_km


def write_gltf(gltf: dict, buffer: bytes, base_path: Path) -> None:
    """Write .gltf, .bin, and .bin referenced internally; caller names base."""
    base_path.write_text(json.dumps(gltf, indent=2) + "\n", encoding="utf-8")
    bin_path = base_path.with_suffix(".bin")
    bin_path.write_bytes(buffer)


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Build a flat constant-width ribbon mesh from an elevated "
                    "centerline GeoJSON (glTF 2.0 output for Godot 4).",
    )
    parser.add_argument(
        "--in", dest="input", default=str(Path("data/m1_elevated.geojson")),
        help="input elevated centerline GeoJSON "
             "(default: data/m1_elevated.geojson)",
    )
    parser.add_argument(
        "--out", default=str(Path("data/m1_road.gltf")),
        help="output glTF base path (writes .gltf + .bin + _meta.json) "
             "(default: data/m1_road.gltf)",
    )
    parser.add_argument(
        "--width", type=float, default=WIDTH_DEFAULT,
        help="ribbon width in meters (default: 7.0)",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)

    coords, elevations, length_km = load_centerline(Path(args.input))
    if len(coords) < 2:
        print("error: centerline needs at least two points", file=sys.stderr)
        return 1

    lat0, lon0 = coords[0][1], coords[0][0]
    gltf, meta = build_gltf(
        coords, elevations, lat0, lon0, args.width, length_km)

    # Recompute binary buffer (build_gltf doesn't return it; rebuild here).
    positions, indices, uvs, normals = ribbon_geometry(
        coords, elevations, lat0, lon0, args.width)
    pos_bytes = struct.pack("<" + "f" * len(positions), *positions)
    norm_bytes = struct.pack("<" + "f" * len(normals), *normals)
    uv_bytes = struct.pack("<" + "f" * len(uvs), *uvs)
    idx_bytes = struct.pack("<" + "H" * len(indices), *indices)
    buffer = pos_bytes + norm_bytes + uv_bytes + idx_bytes

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    write_gltf(gltf, buffer, out_path)

    meta_path = out_path.with_suffix(".meta.json")
    meta_path.write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")

    mesh_length_km = meta["length_km"]
    print(f"points: {len(coords)}")
    print(f"vertices: {meta['vertex_count']}")
    print(f"triangles: {meta['triangle_count']}")
    print(f"mesh centerline length: {mesh_length_km:.3f} km")
    if length_km is not None:
        print(f"input length: {length_km:.3f} km")
        if not meta["length_within_2pct"]:
            print(f"warning: mesh length deviates >2% from input length_km",
                  file=sys.stderr)
    print(f"wrote {out_path} and {meta_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
