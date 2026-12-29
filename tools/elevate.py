"""Sample elevation along a road centerline from SRTM/USGS DEM tiles.

Step 2 of the M1 pipeline: fetch 1x1 degree SRTM tiles (AWS skadi mirror)
covering the centerline bbox, bilinearly interpolate elevation at each point
(with SRTM void -32768 handling), smooth with a moving average, and save an
enriched GeoJSON. Print min/max elevation and total climb.

Standard library only (no new dependencies, per AGENTS.md).
"""

from __future__ import annotations

import argparse
import gzip
import json
import math
import struct
import sys
import urllib.error
import urllib.request
from pathlib import Path

VOID = -32768  # SRTM no-data/void sentinel
DEFAULT_DEM_DIR = Path("data/dem")
DEFAULT_DEM_URL = "https://elevation-tiles-prod.s3.us-east-1.amazonaws.com"
DEFAULT_SMOOTH_WINDOW = 5


def dem_tile_id(lat: float, lon: float) -> str:
    """Return the skadi SRTM tile id (e.g. N37W123) covering (lat, lon).

    Tile id uses the floor of the coordinate: lat 37.9 -> N37, lon -122.1 ->
    W122 (the tile whose top-left corner is at the floored integer).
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
            tiles.add(dem_tile_id(lat, lon))
    return tiles


def tile_url(dem_url: str, tile_id: str) -> str:
    """Build the full URL for a skadi tile (gzipped, lat-band subdir)."""
    return f"{dem_url.rstrip('/')}/skadi/{tile_id[:3]}/{tile_id}.hgt.gz"


def download_tile(dem_url: str, tile_id: str, dest: Path, timeout: int = 60) -> bool:
    """Download a gzipped skadi tile, decompress, and write raw .hgt to dest.

    Returns True if the tile is available after the call, False otherwise.
    """
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists():
        return True
    try:
        with urllib.request.urlopen(tile_url(dem_url, tile_id), timeout=timeout) as resp:
            compressed = resp.read()
    except (urllib.error.URLError, urllib.error.HTTPError, OSError):
        return False
    try:
        raw = gzip.decompress(compressed)
    except OSError:
        return False
    dest.write_bytes(raw)
    return True


def read_hgt(path: Path) -> list[list[int]]:
    """Read an SRTM .hgt file into a square grid of int16 values.

    Tile dimension is derived from file size (1201 for SRTM3, 3601 for SRTM1).
    Row 0 is the northernmost row; column 0 is the westernmost column.
    VOID (-32768) marks no-data cells.
    """
    raw = path.read_bytes()
    n_cells = len(raw) // 2
    dim = int(math.isqrt(n_cells))
    if dim * dim != n_cells:
        raise ValueError(
            f"{path}: file size {len(raw)} is not a square int16 grid"
        )
    values = struct.unpack(">" + "h" * n_cells, raw)
    return [list(values[row * dim : (row + 1) * dim]) for row in range(dim)]


class _TileCache:
    """Lazy, cached reader for SRTM tiles."""

    def __init__(self, dem_url: str, dem_dir: Path, timeout: int = 60) -> None:
        self.dem_url = dem_url
        self.dem_dir = dem_dir
        self.timeout = timeout
        self._grids: dict[str, list[list[int]] | None] = {}

    def grid_for(self, lat: float, lon: float) -> list[list[int]] | None:
        tile_id = dem_tile_id(lat, lon)
        if tile_id in self._grids:
            return self._grids[tile_id]
        dest = self.dem_dir / f"{tile_id}.hgt"
        ok = download_tile(self.dem_url, tile_id, dest, self.timeout)
        grid = read_hgt(dest) if ok else None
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
    from interpolation; if fewer than one non-void cell surrounds the point,
    falls back to the nearest non-void neighbor; returns None if the tile is
    entirely void.
    """
    dim = len(grid)
    r0 = int(math.floor(row))
    c0 = int(math.floor(col))
    fr = row - r0
    fc = col - c0

    # Gather the four surrounding cells (clamped to tile edges).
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

    # No interpolable weight: fall back to nearest non-void neighbor.
    return _nearest_non_void(grid, row, col)


def sample_elevation(
    cache: _TileCache, lat: float, lon: float
) -> float | None:
    """Sample elevation (meters) at (lat, lon), or None if unavailable."""
    # Tile cell coordinates: row decreases northward, col increases eastward.
    tile_id = dem_tile_id(lat, lon)
    lat_floor = math.floor(lat)
    lon_floor = math.floor(lon)
    grid = cache.grid_for(lat, lon)
    if grid is None:
        return None
    dim = len(grid)
    row = (lat_floor + 1 - lat) * (dim - 1)
    col = (lon - lon_floor) * (dim - 1)
    row = max(0.0, min(dim - 1, row))
    col = max(0.0, min(dim - 1, col))
    return bilinear_sample(grid, row, col)


def moving_average(
    data: list[float | None], window: int
) -> list[float | None]:
    """Centered moving average; nulls are skipped, edges use shorter window."""
    if window < 1:
        window = 1
    half = window // 2
    out: list[float | None] = []
    n = len(data)
    for i in range(n):
        vals = []
        for j in range(max(0, i - half), min(n, i + half + 1)):
            v = data[j]
            if v is not None:
                vals.append(v)
        out.append(sum(vals) / len(vals) if vals else None)
    return out


def total_climb(data: list[float | None]) -> float:
    """Sum of positive deltas between consecutive non-null samples."""
    climb = 0.0
    prev: float | None = None
    for v in data:
        if v is None:
            continue
        if prev is not None and v > prev:
            climb += v - prev
        prev = v
    return climb


def enrich_feature(
    feature: dict,
    elevations: list[float | None],
    smooth: list[float | None],
    smooth_window: int,
) -> dict:
    """Add elevation properties to a GeoJSON feature in place."""
    valid = [e for e in elevations if e is not None]
    props = feature.setdefault("properties", {})
    props["elevation_m"] = elevations
    props["elevation_m_smooth"] = smooth
    props["smooth_window"] = smooth_window
    props["elevation_source"] = "AWS skadi SRTM"
    if valid:
        props["elevation_min_m"] = round(min(valid), 1)
        props["elevation_max_m"] = round(max(valid), 1)
    props["total_climb_m"] = round(total_climb(smooth), 1)
    return feature


def load_centerline(path: Path) -> dict:
    """Load a GeoJSON FeatureCollection centerline from path."""
    return json.loads(path.read_text(encoding="utf-8"))


def coords_of(feature: dict) -> list[tuple[float, float]]:
    """Return [(lat, lon), ...] from a GeoJSON LineString feature."""
    raw = feature["geometry"]["coordinates"]  # [[lon, lat], ...]
    return [(c[1], c[0]) for c in raw]


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Sample SRTM elevation along a road centerline and smooth.",
    )
    parser.add_argument(
        "--in", dest="input", default=str(Path("data/m1_centerline.geojson")),
        help="input centerline GeoJSON (default: data/m1_centerline.geojson)",
    )
    parser.add_argument(
        "--out", default=str(Path("data/m1_elevated.geojson")),
        help="output enriched GeoJSON (default: data/m1_elevated.geojson)",
    )
    parser.add_argument(
        "--dem-dir", default=str(DEFAULT_DEM_DIR),
        help="directory to cache SRTM .hgt tiles (default: data/dem/)",
    )
    parser.add_argument(
        "--dem-url", default=DEFAULT_DEM_URL,
        help="base URL for skadi tiles (default: AWS elevation-tiles-prod)",
    )
    parser.add_argument(
        "--smooth-window", type=int, default=DEFAULT_SMOOTH_WINDOW,
        help="moving-average window in points (default: 5)",
    )
    parser.add_argument(
        "--timeout", type=int, default=60,
        help="tile download timeout in seconds (default: 60)",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)

    geojson = load_centerline(Path(args.input))
    if geojson.get("type") != "FeatureCollection" or not geojson.get("features"):
        print("error: input must be a non-empty FeatureCollection", file=sys.stderr)
        return 1
    feature = geojson["features"][0]
    coords = coords_of(feature)
    if len(coords) < 2:
        print("error: centerline needs at least two points", file=sys.stderr)
        return 1

    lats = [c[0] for c in coords]
    lons = [c[1] for c in coords]
    bbox = (min(lats), min(lons), max(lats), max(lons))

    cache = _TileCache(args.dem_url, Path(args.dem_dir), args.timeout)

    elevations: list[float | None] = []
    missing = 0
    for lat, lon in coords:
        e = sample_elevation(cache, lat, lon)
        elevations.append(e)
        if e is None:
            missing += 1

    smooth = moving_average(elevations, args.smooth_window)

    props = feature.setdefault("properties", {})
    props["elevation_m"] = elevations
    props["elevation_m_smooth"] = smooth
    props["smooth_window"] = args.smooth_window
    props["elevation_source"] = "AWS skadi SRTM"
    valid = [e for e in elevations if e is not None]
    if valid:
        props["elevation_min_m"] = round(min(valid), 1)
        props["elevation_max_m"] = round(max(valid), 1)
    props["total_climb_m"] = round(total_climb(smooth), 1)

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(geojson, indent=2) + "\n", encoding="utf-8")

    print(f"points: {len(coords)}")
    print(f"elevation samples: {len(valid)} valid, {missing} missing")
    if valid:
        print(f"elevation: {min(valid):.1f} m to {max(valid):.1f} m")
    print(f"total climb: {total_climb(smooth):.1f} m")
    print(f"wrote {out_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
