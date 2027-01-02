"""Build a heightmap terrain mesh from cached SRTM DEM tiles.

Step 2 of the M2 pipeline: sample SRTM1 tiles (cached in data/dem/) over a
bounding box covering the M1 road plus margin, build a regular grid heightmap
in the same local-meter frame/origin as build_road.py, and export as glTF 2.0
(.gltf + .bin) plus road metadata JSON.

Prints vertex count, triangle count, terrain elevation range and mesh extent.

Standard library only (no new dependencies, per AGENTS.md).

Interpolation note: SRTM1 cells are ~24 m E-W x 31 m N-S at 38 N. We resample
to a 7.5 m regular grid by bilinear interpolation. This is fine for
visualization (hill shape) but not for measurement; elevation values are
approximate between sampled cells.
"""

from __future__ import annotations

from collections.abc import Iterable
import argparse
import array
import json
import math
import struct
import sys
from pathlib import Path

EARTH_RADIUS_M = 6_371_000.0
VOID = -32768  # SRTM no-data/void sentinel
DEFAULT_RESOLUTION_M = 7.5
DEFAULT_MARGIN_M = 500.0  # margin around the road bbox
DEFAULT_CORRIDOR_M = 50.0   # carving corridor half-width around centerline
DEFAULT_INNER_M = 18.0      # full carve (terrain snapped to road) within this distance
DEFAULT_OFFSET_M = 0.05     # terrain sits this much below road inside corridor
LAT_DEG_M = 111_132.0  # approx meters per degree of latitude


def haversine(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """Great-circle distance between two (lat, lon) points in meters."""
    phi1 = math.radians(lat1)
    phi2 = math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dlambda = math.radians(lon2 - lon1)
    h = (math.sin(dphi / 2) ** 2
         + math.cos(phi1) * math.cos(phi2) * math.sin(dlambda / 2) ** 2)
    return 2 * EARTH_RADIUS_M * math.asin(math.sqrt(h))


def cell_for(lat: float, lon: float) -> str:
    """Return the skadi SRTM tile id (e.g. N37W123) covering (lat, lon).

    Tile id uses the floor of the coordinate: lat 37.9 -> N37, lon -122.1 ->
    W123 (the tile whose top-left/SW corner is at the floored integer).
    """
    lat_floor = math.floor(lat)
    lon_floor = math.floor(lon)
    lat_hemi = "N" if lat_floor >= 0 else "S"
    lon_hemi = "E" if lon_floor >= 0 else "W"
    return f"{lat_hemi}{abs(lat_floor):02d}{lon_hemi}{abs(lon_floor):03d}"


def dem_tile_ids_for_bbox(
    south: float, west: float, north: float, east: float
) -> set[str]:
    """Return the set of skadi tile ids needed to cover a bounding box."""
    tiles: set[str] = set()
    for lat in range(math.floor(south), math.floor(north) + 1):
        for lon in range(math.floor(west), math.floor(east) + 1):
            tiles.add(cell_for(lat, lon))
    return tiles


def read_hgt(path: Path) -> list[list[int]]:
    """Read an SRTM .hgt file into a square grid of int16 values.

    Tile dimension is derived from file size (1201 for SRTM3, 3601 for SRTM1).
    Row 0 is the northernmost row; column 0 is the westernmost column.
    VOID (-32768) marks no-data cells.

    Uses array.array + tolist() (C-speed) so a 3601x3601 SRTM1 tile loads in
    seconds rather than minutes.
    """
    raw = path.read_bytes()
    n_cells = len(raw) // 2
    dim = int(math.isqrt(n_cells))
    if dim * dim != n_cells:
        raise ValueError(
            f"{path}: file size {len(raw)} is not a square int16 grid"
        )
    values = array.array("h", raw)
    # SRTM .hgt is big-endian; swap on little-endian machines.
    if sys.byteorder == "little":
        values.byteswap()
    values = values.tolist()  # C-speed conversion to Python ints
    return [values[row * dim : (row + 1) * dim] for row in range(dim)]


class _TileCache:
    """Lazy, cached reader for SRTM tiles from a local directory."""

    def __init__(self, dem_dir: Path) -> None:
        self.dem_dir = dem_dir
        self._grids: dict[str, list[list[int]] | None] = {}

    def grid_for(self, lat: float, lon: float) -> list[list[int]] | None:
        tile_id = cell_for(lat, lon)
        if tile_id in self._grids:
            return self._grids[tile_id]
        path = self.dem_dir / f"{tile_id}.hgt"
        grid = read_hgt(path) if path.exists() else None
        self._grids[tile_id] = grid
        return grid


def _nearest_non_void(
    grid: list[list[int]], row: float, col: float
) -> int | None:
    """Return the nearest non-void cell value to fractional (row, col)."""
    dim = len(grid)
    best: int | None = None
    best_d = math.inf
    for r in range(dim):
        for c in range(dim):
            if grid[r][c] == VOID:
                continue
            d = (r - row) ** 2 + (c - col) ** 2
            if d < best_d:
                best_d = d
                best = grid[r][c]
    return best


def bilinear_sample(
    grid: list[list[int]], row: float, col: float
) -> float | None:
    """Bilinearly interpolate elevation at fractional (row, col).

    row/col are in tile-cell coordinates (0..dim-1). VOID cells are excluded
    from interpolation; if no interpolable weight, falls back to the nearest
    non-void neighbor; returns None if the tile is entirely void.
    """
    dim = len(grid)
    r0 = int(math.floor(row))
    c0 = int(math.floor(col))
    fr = row - r0
    fc = col - c0

    cells = []
    for r, c, w in (
        (r0, c0, (1 - fr) * (1 - fc)),
        (r0, min(c0 + 1, dim - 1), (1 - fr) * fc),
        (min(r0 + 1, dim - 1), c0, fr * (1 - fc)),
        (min(r0 + 1, dim - 1), min(c0 + 1, dim - 1), fr * fc),
    ):
        val = grid[r][c]
        if val != VOID and w > 0:
            cells.append((val, w))

    if cells:
        total_w = sum(w for _, w in cells)
        if total_w > 0:
            return sum(v * w for v, w in cells) / total_w

    return _nearest_non_void(grid, row, col)


def equirectangular_project(
    lat: float, lon: float, elev: float,
    lat0: float, lon0: float
) -> tuple[float, float, float]:
    """Project (lat, lon, elev) into local meters relative to (lat0, lon0).

    Returns (x_east, y_up, z_north) matching build_road.py's convention so
    terrain and ribbon share one local frame.
    """
    lat0_rad = math.radians(lat0)
    x = math.radians(lon - lon0) * math.cos(lat0_rad) * EARTH_RADIUS_M
    y = elev
    z = math.radians(lat - lat0) * EARTH_RADIUS_M
    return x, y, z


def terrain_bbox(
    road_bbox: tuple[float, float, float, float],
    margin_m: float,
    lat0: float,
    lon0: float,
) -> tuple[float, float, float, float]:
    """Return (south, west, north, east) expanded by margin_m around the road.

    margin_m is converted to degrees (lat ~111132 m/deg, lon scaled by cos).
    No cell snapping: the expanded box stays tight around the road so the
    heightmap grid stays small (road + margin only, not a whole 1 deg tile).
    """
    south, west, north, east = road_bbox
    lat0_rad = math.radians(lat0)
    m_per_deg_lon = LAT_DEG_M * math.cos(lat0_rad)
    d_lat = margin_m / LAT_DEG_M
    d_lon = margin_m / m_per_deg_lon if m_per_deg_lon > 0 else 0.0
    return (south - d_lat, west - d_lon, north + d_lat, east + d_lon)


def project_latlon(
    lat: float, lon: float, lat0: float, lon0: float
) -> tuple[float, float]:
    """Project (lat, lon) into local (x_east, z_north) meters relative to origin.

    Same equirectangular convention as build_road.py / equirectangular_project.
    """
    lat0_rad = math.radians(lat0)
    x = math.radians(lon - lon0) * math.cos(lat0_rad) * EARTH_RADIUS_M
    z = math.radians(lat - lat0) * EARTH_RADIUS_M
    return x, z


def blend_factor(dist: float, inner_m: float, corridor_m: float) -> float:
    """Blend factor for terrain carving at distance from centerline.

    Returns 1.0 (full carve) at or inside inner_m, 0.0 (no carve) at or
    outside corridor_m, and a smooth cosine falloff in between.
    """
    if dist <= inner_m:
        return 1.0
    if dist >= corridor_m:
        return 0.0
    # Smoothstep from 1.0 at inner_m to 0.0 at corridor_m.
    t = (dist - inner_m) / (corridor_m - inner_m)
    return 1.0 - (3.0 * t * t - 2.0 * t * t * t)


def segment_distance_and_height(
    seg: tuple[tuple[float, float, float], tuple[float, float, float]],
    x: float,
    z: float,
) -> tuple[float, float]:
    """Return (distance, road elevation) from (x, z) to a centerline segment.

    Distance is the perpendicular distance to the segment, clamped to its
    endpoints; the elevation is the road elevation linearly interpolated at
    the closest point.
    """
    (x0, z0, e0), (x1, z1, e1) = seg
    dx = x1 - x0
    dz = z1 - z0
    seg_len_sq = dx * dx + dz * dz
    if seg_len_sq == 0.0:
        return math.hypot(x - x0, z - z0), e0
    t = ((x - x0) * dx + (z - z0) * dz) / seg_len_sq
    t = max(0.0, min(1.0, t))
    px = x0 + t * dx
    pz = z0 + t * dz
    return math.hypot(x - px, z - pz), e0 + t * (e1 - e0)


def nearest_segment(
    x: float, z: float, segments: list[tuple[tuple[float, float, float], tuple[float, float, float]]]
) -> tuple[float, int]:
    """Return (distance, segment_index) of the nearest centerline segment to (x, z).

    Each segment is ((x0, z0, elev0), (x1, z1, elev1)). Distance is the
    perpendicular distance to the segment, clamped to its endpoints.
    """
    best_dist = math.inf
    best_idx = 0
    for i, seg in enumerate(segments):
        d, _ = segment_distance_and_height(seg, x, z)
        if d < best_dist:
            best_dist = d
            best_idx = i
    return best_dist, best_idx


def segment_height_at(
    candidates: list[tuple[tuple[float, float, float], tuple[float, float, float]]],
    idx: int,
    x: float,
    z: float,
) -> float:
    """Road elevation at the closest point on candidates[idx] to (x, z)."""
    _, elev = segment_distance_and_height(candidates[idx], x, z)
    return elev


def carve_vertex(
    terrain_elev: float,
    x: float,
    z: float,
    candidates: list[tuple[tuple[float, float, float], tuple[float, float, float]]],
    inner_m: float,
    corridor_m: float,
    offset_m: float,
) -> float:
    """Carve a single terrain vertex toward the road.

    Blends terrain elevation toward (road elevation - offset_m) using the
    blend factor based on distance to the nearest centerline segment.
    Inside the snap band (distance <= inner_m) the target is the highest
    nearby road elevation, so a stacked hairpin leg cannot leave another
    road leg floating above the terrain. Returns the new elevation.
    """
    dist, seg_idx = nearest_segment(x, z, candidates)
    b = blend_factor(dist, inner_m, corridor_m)
    if b <= 0.0:
        return terrain_elev
    road_elev = segment_height_at(candidates, seg_idx, x, z)
    if dist <= inner_m:
        best = road_elev
        for seg in candidates:
            d2, e2 = segment_distance_and_height(seg, x, z)
            if d2 <= inner_m and e2 > best:
                best = e2
        road_elev = best
    target_elev = road_elev - offset_m
    return terrain_elev * (1.0 - b) + target_elev * b


Point = tuple[float, float, float]


def clip(poly: list[Point], a: int, b: int, limit: float) -> list[Point]:
    """Clip (column, row, height) to a*column + b*row <= limit."""
    if not poly:
        return []
    out = []
    x, z, y = poly[-1]
    d = a*x + b*z - limit
    for u, v, h in poly:
        e = a*u + b*v - limit
        if (d > 0) != (e > 0):
            t = d / (d - e)
            out.append((x+t*(u-x), z+t*(v-z), y+t*(h-y)))
        if e <= 0:
            out.append((u, v, h))
        x, z, y, d = u, v, h, e
    return out


def clear_faces(grid: list[Point], cols: int, faces: Iterable[list[Point]],
                gap: float) -> None:
    """Bound the affine height difference over every overlap, including edges."""
    x0, _, z0 = grid[0]
    dx, dz = grid[1][0] - x0, z0 - grid[cols][2]
    drops: dict[int, float] = {}
    for face in faces:
        poly = [((x-x0)/dx, (z0-z)/dz, y) for x, y, z in face]
        us, vs, _ = zip(*poly)
        if min(us) < 0 or min(vs) < 0 or max(us) >= cols-1 or max(vs) >= len(grid)//cols-1:
            raise ValueError("Road corridor outside terrain. Increase --margin.")
        for r in range(int(min(vs)), int(max(vs))+1):
            strip = clip(clip(poly, 0, -1, -r), 0, 1, r+1)
            for c in range(int(min(us)), int(max(us))+1):
                cell = clip(clip(strip, -1, 0, -c), 1, 0, c+1)
                i = r*cols + c
                for sign, corner in ((1, i), (-1, i+cols+1)):
                    overlap = clip(cell, sign, sign, sign*(r+c+1))
                    if not overlap:
                        continue
                    # Plane through the shared diagonal and the opposite corner.
                    east, south = grid[i+1][1], grid[i+cols][1]
                    origin = grid[corner][1]
                    if sign < 0:
                        origin = east + south - origin
                    excess = max(origin + (u-c)*(east-origin) + (v-r)*(south-origin)
                                 - h + gap for u, v, h in overlap)
                    if excess > 0:
                        for j in (corner, i+1, i+cols):
                            drops[j] = max(drops.get(j, 0.0), excess)
    for j, drop in drops.items():
        x, y, z = grid[j]
        grid[j] = x, y-drop, z


def corridor_faces(segments: list[tuple[Point, Point]], radius: float) -> Iterable[list[Point]]:
    """Segment strips with conservative square caps enclosing round ends."""
    for (x, z, y), (u, v, h) in segments:
        length = math.hypot(u-x, v-z)
        if not length:
            continue
        a, b = radius*(u-x)/length, radius*(v-z)/length
        left, right = (x-b, y, z+a), (x+b, y, z-a)
        end_l, end_r = (u-b, h, v+a), (u+b, h, v-a)
        yield [left, right, end_r, end_l]
        for l, r, direction in ((left, right, -1), (end_l, end_r, 1)):
            yield [l, r, (r[0]+direction*a, r[1], r[2]+direction*b),
                   (l[0]+direction*a, l[1], l[2]+direction*b)]


def heightmap_grid(
    bbox: tuple[float, float, float, float],
    resolution_m: float,
    lat0: float, lon0: float,
    elev_getter,
) -> tuple[int, int, list[tuple[float, float, float]], list[float]]:
    """Build a regular grid over bbox in local meters.

    Returns (rows, cols, coords, elevations) where coords are (x_east,
    y_up, z_north) and elevations mirror coords[i][1]. Row 0 is the
    northernmost row; column 0 is the westernmost column.

    elev_getter is either a dict {(lat, lon): elev} or a callable
    (lat, lon) -> elev | None. Missing elevations fall back to 0.0.
    """
    south, west, north, east = bbox
    if callable(elev_getter):
        get_elev = elev_getter
    else:
        edict = elev_getter

        def get_elev(lat: float, lon: float) -> float:
            return edict.get((lat, lon), 0.0)

    lat0_rad = math.radians(lat0)

    # Columns (east/west) and rows (north/south) at the given resolution.
    # Compute meters-per-degree at origin.
    m_per_deg_lat = LAT_DEG_M
    m_per_deg_lon = LAT_DEG_M * math.cos(lat0_rad)

    # Convert bbox corners to local meters relative to origin.
    def to_local(lat: float, lon: float) -> tuple[float, float]:
        x = math.radians(lon - lon0) * math.cos(lat0_rad) * EARTH_RADIUS_M
        z = math.radians(lat - lat0) * EARTH_RADIUS_M
        return x, z

    x_w, z_s = to_local(south, west)   # south-west corner (west, south)
    x_e, z_n = to_local(north, east)   # north-east corner (east, north)

    cols = max(2, int(math.floor((x_e - x_w) / resolution_m)) + 1)
    rows = max(2, int(math.floor((z_n - z_s) / resolution_m)) + 1)

    coords: list[tuple[float, float, float]] = []
    elevs: list[float] = []
    for r in range(rows):
        # Row 0 = northernmost.
        frac_r = r / (rows - 1)
        z = z_n - frac_r * (z_n - z_s)
        lat = lat0 + math.degrees(z / EARTH_RADIUS_M)
        for c in range(cols):
            frac_c = c / (cols - 1)
            x = x_w + frac_c * (x_e - x_w)
            lon = lon0 + math.degrees(x / (EARTH_RADIUS_M * math.cos(lat0_rad)))
            elev = get_elev(lat, lon)
            if elev is None:
                elev = 0.0
            coords.append((x, elev, z))
            elevs.append(elev)
    return rows, cols, coords, elevs


def vertex_normal(
    verts: list[tuple[float, float, float]],
    rows: int, cols: int,
) -> list[tuple[float, float, float]]:
    """Per-vertex normals via central differences; edges use one-sided.

    Returns a list of unit (nx, ny, nz) tuples.
    """
    normals: list[tuple[float, float, float]] = []
    for r in range(rows):
        for c in range(cols):
            idx = r * cols + c
            cx, cy, cz = verts[idx]
            # Neighbors in x (east) and z (north) directions.
            xp = verts[idx + 1] if c < cols - 1 else None
            xm = verts[idx - 1] if c > 0 else None
            zp = verts[idx + cols] if r < rows - 1 else None  # south (lower z)
            zm = verts[idx - cols] if r > 0 else None         # north (higher z)

            # Tangents in x and z directions.
            if xp and xm:
                tx = (xp[0] - xm[0], xp[1] - xm[1], xp[2] - xm[2])
            elif xp:
                tx = (xp[0] - cx, xp[1] - cy, xp[2] - cz)
            elif xm:
                tx = (cx - xm[0], cy - xm[1], cz - xm[2])
            else:
                tx = (1.0, 0.0, 0.0)

            if zp and zm:
                tz = (zm[0] - zp[0], zm[1] - zp[1], zm[2] - zp[2])  # north - south
            elif zp:
                tz = (cx - zp[0], cy - zp[1], cz - zp[2])
            elif zm:
                tz = (zm[0] - cx, zm[1] - cy, zm[2] - cz)
            else:
                tz = (0.0, 0.0, 1.0)

            # Normal = cross(tz, tx) -> +Y up for typical terrain
            # (tz points north, tx points east; north x east = up).
            nx = tz[1] * tx[2] - tz[2] * tx[1]
            ny = tz[2] * tx[0] - tz[0] * tz[2]
            nz = tz[0] * tx[1] - tz[1] * tx[0]
            mag = math.sqrt(nx * nx + ny * ny + nz * nz)
            if mag > 0:
                normals.append((nx / mag, ny / mag, nz / mag))
            else:
                normals.append((0.0, 1.0, 0.0))
    return normals


def build_gltf(
    verts: list[tuple[float, float, float]],
    normals: list[tuple[float, float, float]],
    uvs: list[tuple[float, float]],
    indices: list[int],
    origin_lat: float,
    origin_lon: float,
    resolution_m: float,
    elev_min: float,
    elev_max: float,
) -> tuple[dict, dict]:
    """Build glTF 2.0 (.gltf + .bin) terrain mesh and metadata.

    Returns (gltf_json, meta_dict).
    """
    positions = [c for v in verts for c in v]
    normals_flat = [c for n in normals for c in n]
    uvs_flat = [c for uv in uvs for c in uv]

    vertex_count = len(verts)
    triangle_count = len(indices) // 3

    pos_bytes = struct.pack("<" + "f" * len(positions), *positions)
    norm_bytes = struct.pack("<" + "f" * len(normals_flat), *normals_flat)
    uv_bytes = struct.pack("<" + "f" * len(uvs_flat), *uvs_flat)

    # Index component type: uint16 for small meshes, uint32 for larger ones
    # (glTF max uint16 index is 65535).
    if len(indices) > 0 and max(indices) > 65535:
        idx_component = 5125  # UNSIGNED_INT
        idx_fmt = "I"
        idx_bytes = 4
    else:
        idx_component = 5123  # UNSIGNED_SHORT
        idx_fmt = "H"
        idx_bytes = 2
    idx_bytes_data = struct.pack("<" + idx_fmt * len(indices), *indices)

    buffer = pos_bytes + norm_bytes + uv_bytes + idx_bytes_data
    offsets = {}
    off = 0
    for name, data in (("POSITION", pos_bytes), ("NORMAL", norm_bytes),
                       ("TEXCOORD_0", uv_bytes), ("INDICES", idx_bytes_data)):
        offsets[name] = off
        off += len(data)

    xs = positions[0::3]
    ys = positions[1::3]
    zs = positions[2::3]
    gltf = {
        "asset": {
            "version": "2.0",
            "generator": "east-bay-backroads build_terrain.py",
        },
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": "terrain"}],
        "meshes": [{
            "name": "terrain",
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
            {"bufferView": 0,
             "componentType": 5126, "count": vertex_count,
             "type": "VEC3", "max": [max(xs), max(ys), max(zs)],
             "min": [min(xs), min(ys), min(zs)]},
            {"bufferView": 1,
             "componentType": 5126, "count": vertex_count, "type": "VEC3"},
            {"bufferView": 2,
             "componentType": 5126, "count": vertex_count, "type": "VEC2"},
            {"bufferView": 3,
             "componentType": idx_component, "count": len(indices), "type": "SCALAR"},
        ],
        "bufferViews": [
            {"buffer": 0, "byteOffset": offsets["POSITION"],
             "byteLength": len(positions) * 4, "target": 34962},
            {"buffer": 0, "byteOffset": offsets["NORMAL"],
             "byteLength": len(normals_flat) * 4, "target": 34962},
            {"buffer": 0, "byteOffset": offsets["TEXCOORD_0"],
             "byteLength": len(uvs_flat) * 4, "target": 34962},
            {"buffer": 0, "byteOffset": offsets["INDICES"],
             "byteLength": len(indices) * idx_bytes, "target": 34963},
        ],
        "buffers": [{"byteLength": len(buffer), "uri": "terrain.bin"}],
    }

    extent_x = max(xs) - min(xs) if xs else 0.0
    extent_z = max(zs) - min(zs) if zs else 0.0
    meta = {
        "origin_lat": origin_lat,
        "origin_lon": origin_lon,
        "resolution_m": resolution_m,
        "vertex_count": vertex_count,
        "triangle_count": triangle_count,
        "elev_min_m": round(elev_min, 1),
        "elev_max_m": round(elev_max, 1),
        "extent_x_m": round(extent_x, 1),
        "extent_z_m": round(extent_z, 1),
        "elevation_source": "AWS skadi SRTM",
    }
    return gltf, meta


def load_centerline_bbox(path: Path) -> tuple[float, float, float, float]:
    """Return (south, west, north, east) road bbox from elevated GeoJSON."""
    data = json.loads(path.read_text(encoding="utf-8"))
    if data.get("type") != "FeatureCollection" or not data.get("features"):
        raise ValueError("input must be a non-empty FeatureCollection")
    raw = data["features"][0]["geometry"]["coordinates"]  # [[lon, lat], ...]
    lats = [c[1] for c in raw]
    lons = [c[0] for c in raw]
    return (min(lats), min(lons), max(lats), max(lons))


def load_meta_origin(path: Path) -> tuple[float, float]:
    """Return (origin_lat, origin_lon) from road metadata JSON."""
    data = json.loads(path.read_text(encoding="utf-8"))
    return float(data["origin_lat"]), float(data["origin_lon"])


def write_gltf(gltf: dict, buffer: bytes, base_path: Path) -> None:
    """Write .gltf, .bin and reference bin by filename."""
    gltf["buffers"][0]["uri"] = base_path.with_suffix(".bin").name
    base_path.write_text(json.dumps(gltf, indent=2) + "\n", encoding="utf-8")
    bin_path = base_path.with_suffix(".bin")
    bin_path.write_bytes(buffer)


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Build a heightmap terrain mesh from cached SRTM DEM "
                    "tiles (glTF 2.0 output for Godot 4).",
    )
    parser.add_argument(
        "--in", dest="input", default=str(Path("data/dem")),
        help="directory containing cached SRTM .hgt tiles "
             "(default: data/dem)",
    )
    parser.add_argument(
        "--out", default=str(Path("data/m1_terrain.gltf")),
        help="output glTF base path (writes .gltf + .bin + _meta.json) "
             "(default: data/m1_terrain.gltf)",
    )
    parser.add_argument(
        "--centerline", default=str(Path("data/m1_elevated.geojson")),
        help="elevated centerline GeoJSON for road bbox + origin "
             "(default: data/m1_elevated.geojson)",
    )
    parser.add_argument(
        "--resolution", type=float, default=DEFAULT_RESOLUTION_M,
        help="grid spacing in meters (default: 7.5)",
    )
    parser.add_argument(
        "--margin", type=float, default=DEFAULT_MARGIN_M,
        help="margin around road bbox in meters (default: 500.0)",
    )
    parser.add_argument(
        "--corridor-m", type=float, default=DEFAULT_CORRIDOR_M,
        help="carving corridor half-width around centerline in meters "
             "(default: 50.0)",
    )
    parser.add_argument(
        "--inner-m", type=float, default=DEFAULT_INNER_M,
        help="full carve distance from centerline in meters (default: 18.0)",
    )
    parser.add_argument(
        "--offset-m", type=float, default=DEFAULT_OFFSET_M,
        help="terrain sits this much below road inside corridor in meters "
             "(default: 0.05)",
    )
    parser.add_argument(
        "--apron-m", type=float, default=1.25,
        help="gravel apron half-width beyond the road edge to carve to road "
             "height exactly, in meters (default: 1.25)",
    )
    parser.add_argument(
        "--apron-offset-m", type=float, default=0.0,
        help="terrain sits this much below road inside the apron band in "
             "meters (default: 0.0)",
    )
    parser.add_argument("--road-meta", type=Path, default=Path("data/m1_road.meta.json"))
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)

    # Road origin (shared local frame with build_road.py).
    lat0, lon0 = load_meta_origin(args.road_meta)
    width = json.loads(args.road_meta.read_text())["width_m"]

    # Road bbox + margin -> terrain bbox.
    road_bbox = load_centerline_bbox(Path(args.centerline))
    bbox = terrain_bbox(road_bbox, args.margin, lat0, lon0)

    # Tile cache over the dem dir.
    cache = _TileCache(Path(args.input))

    def get_elev(lat: float, lon: float) -> float | None:
        grid = cache.grid_for(lat, lon)
        if grid is None:
            return None
        dim = len(grid)
        lat_floor = math.floor(lat)
        lon_floor = math.floor(lon)
        row = (lat_floor + 1 - lat) * (dim - 1)
        col = (lon - lon_floor) * (dim - 1)
        row = max(0.0, min(dim - 1, row))
        col = max(0.0, min(dim - 1, col))
        return bilinear_sample(grid, row, col)

    rows, cols, coords, elevs = heightmap_grid(
        bbox, args.resolution, lat0, lon0, get_elev)

    # Load centerline and project to local-meter segments with elevations.
    data = json.loads(Path(args.centerline).read_text())
    feats = data["features"][0]
    raw_coords = feats["geometry"]["coordinates"]  # [[lon, lat], ...]
    road_elevs = feats["properties"]["elevation_m"]
    segments: list[tuple[tuple[float, float, float], tuple[float, float, float]]] = []
    for i in range(len(raw_coords) - 1):
        x0, z0 = project_latlon(raw_coords[i][1], raw_coords[i][0], lat0, lon0)
        x1, z1 = project_latlon(raw_coords[i + 1][1], raw_coords[i + 1][0], lat0, lon0)
        e0 = road_elevs[i] if i < len(road_elevs) else 0.0
        e1 = road_elevs[i + 1] if i + 1 < len(road_elevs) else 0.0
        segments.append(((x0, z0, e0), (x1, z1, e1)))

    # Carve terrain toward road elevation within corridor; recompute normals.
    # Index only vertices within the expanded bounding box of each segment.
    west, _, north = coords[0]
    dx, dz = coords[1][0]-west, north-coords[cols][2]
    nearby: dict[int, list[tuple[Point, Point]]] = {}
    pad = args.corridor_m
    for start, end in segments:
        x, z, _ = start
        u, v, _ = end
        for r in range(max(0, int((north-max(z,v)-pad)/dz)),
                       min(rows, int((north-min(z,v)+pad)/dz)+1)):
            for c in range(max(0, int((min(x,u)-pad-west)/dx)),
                           min(cols, int((max(x,u)+pad-west)/dx)+1)):
                nearby.setdefault(r*cols+c, []).append((start, end))
    gap = max(0.05, args.offset_m) + 0.01  # float32 export margin
    half_width = width / 2.0
    apron_outer = half_width + args.apron_m  # road edge + apron width
    for idx, candidates in nearby.items():
        x, y, z = coords[idx]
        dist, _seg = nearest_segment(x, z, candidates)
        # Carve the apron band to road height exactly so wheel contact height
        # is continuous across the road edge; blend to road - gap beyond it.
        off = args.apron_offset_m if dist <= apron_outer else gap
        coords[idx] = x, carve_vertex(y, x, z, candidates, args.inner_m, pad, off), z

    from build_road import ribbon_geometry
    positions, triangles, _, _ = ribbon_geometry(raw_coords, road_elevs, lat0, lon0, width)
    ribbon = list(zip(positions[::3], positions[1::3], positions[2::3]))
    clear_faces(coords, cols, corridor_faces(segments, width/2 + 1), gap)
    clear_faces(coords, cols, ([ribbon[j] for j in triangles[i:i+3]]
                               for i in range(0, len(triangles), 3)), gap)
    elevs = [point[1] for point in coords]
    normals = vertex_normal(coords, rows, cols)

    # UVs: u along-track (col), v cross-track (row).
    uvs: list[tuple[float, float]] = []
    for r in range(rows):
        for c in range(cols):
            u = c / (cols - 1) if cols > 1 else 0.0
            v = r / (rows - 1) if rows > 1 else 0.0
            uvs.append((u, v))

    # Indices: quads -> 2 triangles, +Y-up winding.
    indices: list[int] = []
    for r in range(rows - 1):
        for c in range(cols - 1):
            a = r * cols + c
            b = r * cols + (c + 1)
            cc = (r + 1) * cols + c
            d = (r + 1) * cols + (c + 1)
            indices.extend([a, b, cc])
            indices.extend([b, d, cc])

    elev_min = min(elevs) if elevs else 0.0
    elev_max = max(elevs) if elevs else 0.0
    gltf, meta = build_gltf(
        coords, normals, uvs, indices,
        lat0, lon0, args.resolution, elev_min, elev_max)

    # Pack binary buffer.
    positions = [c for v in coords for c in v]
    normals_flat = [c for n in normals for c in n]
    uvs_flat = [c for uv in uvs for c in uv]
    pos_bytes = struct.pack("<" + "f" * len(positions), *positions)
    norm_bytes = struct.pack("<" + "f" * len(normals_flat), *normals_flat)
    uv_bytes = struct.pack("<" + "f" * len(uvs_flat), *uvs_flat)
    if len(indices) > 0 and max(indices) > 65535:
        idx_bytes = struct.pack("<" + "I" * len(indices), *indices)
    else:
        idx_bytes = struct.pack("<" + "H" * len(indices), *indices)
    buffer = pos_bytes + norm_bytes + uv_bytes + idx_bytes

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    write_gltf(gltf, buffer, out_path)

    meta_path = out_path.with_suffix(".meta.json")
    meta.update(rows=rows, cols=cols, x_min=west, z_max=north, dx=dx, dz=dz,
                heights=[round(y, 5) for y in elevs], attribution="© OpenStreetMap contributors")
    meta_path.write_text(json.dumps(meta) + "\n", encoding="utf-8")

    extent_x = max(v[0] for v in coords) - min(v[0] for v in coords)
    extent_z = max(v[2] for v in coords) - min(v[2] for v in coords)
    print(f"grid: {rows} x {cols} @ {args.resolution} m")
    print(f"vertices: {len(coords)}")
    print(f"triangles: {len(indices)//3}")
    print(f"terrain elevation: {elev_min:.1f} m to {elev_max:.1f} m")
    print(f"mesh extent: {extent_x:.1f} m (x/east) x {extent_z:.1f} m (z/north)")
    print(f"clearance bound: {gap:.3f} m within {width/2+1:.2f} m and under ribbon")
    print(f"wrote {out_path} and {meta_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
