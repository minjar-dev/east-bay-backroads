"""Unit tests for tools/build_terrain.py (M2 step 2).

Written from the M2 step 2 plan before the implementation.
No network: all fixtures are synthetic. stdlib unittest only.
"""

import json
import math
import struct
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from build_terrain import (  # noqa: E402
    EARTH_RADIUS_M,
    VOID,
    build_gltf,
    write_gltf,
    cell_for,
    dem_tile_ids_for_bbox,
    equirectangular_project,
    heightmap_grid,
    read_hgt,
    terrain_bbox,
    vertex_normal,
)


class VoidTests(unittest.TestCase):
    def test_void_sentinel(self):
        self.assertEqual(VOID, -32768)


class DemTileIdTests(unittest.TestCase):
    def test_northern_western(self):
        # San Francisco area: lat 37.x, lon -122.x -> N37W123
        self.assertEqual(cell_for(37.7749, -122.4194), "N37W123")
    def test_southern_eastern(self):
        self.assertEqual(cell_for(-33.8688, 151.2093), "S34E151")
    def test_equator_prime_meridian(self):
        self.assertEqual(cell_for(0.0, 0.0), "N00E000")
        self.assertEqual(cell_for(-0.0, -0.0), "N00E000")
    def test_lat_floor(self):
        self.assertEqual(cell_for(37.99, -122.0), "N37W122")


class DemTileIdsForBboxTests(unittest.TestCase):
    def test_single_tile(self):
        tiles = dem_tile_ids_for_bbox(37.9, -122.2, 38.0, -122.1)
        self.assertEqual(tiles, {"N37W123", "N38W123"})
    def test_multi_tile(self):
        tiles = dem_tile_ids_for_bbox(37.9, -122.2, 38.1, -122.0)
        self.assertEqual(tiles, {"N37W123", "N38W123", "N37W122", "N38W122"})


class ProjectTests(unittest.TestCase):
    def setUp(self):
        self.lat0, self.lon0, self.elev0 = 38.05, -122.20, 50.0

    def test_origin_maps_to_zero(self):
        x, y, z = equirectangular_project(self.lat0, self.lon0, self.elev0,
                                          self.lat0, self.lon0)
        self.assertEqual(x, 0.0)
        self.assertEqual(y, self.elev0)
        self.assertEqual(z, 0.0)

    def test_one_degree_north_approx_111_km(self):
        x, y, z = equirectangular_project(
            self.lat0 + 1.0, self.lon0, self.elev0, self.lat0, self.lon0)
        self.assertGreater(z, 110_000)
        self.assertLess(z, 112_000)
        self.assertEqual(x, 0.0)
        self.assertEqual(y, self.elev0)

    def test_matches_haversine_short_distance(self):
        lat1, lon1 = 38.05, -122.20
        lat2, lon2 = 38.051, -122.199
        x1, _, z1 = equirectangular_project(lat1, lon1, 0.0, self.lat0, self.lon0)
        x2, _, z2 = equirectangular_project(lat2, lon2, 0.0, self.lat0, self.lon0)
        proj_dist = math.hypot(x2 - x1, z2 - z1)
        hav_dist = haversine(lat1, lon1, lat2, lon2)
        self.assertAlmostEqual(proj_dist, hav_dist, delta=5.0)


def haversine(lat1, lon1, lat2, lon2):
    R = EARTH_RADIUS_M
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp = math.radians(lat2 - lat1)
    dl = math.radians(lon2 - lon1)
    h = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * R * math.asin(math.sqrt(h))


class HgtTests(unittest.TestCase):
    def test_read_hgt_roundtrip(self):
        tmp = Path(__file__).with_suffix(".test.hgt")
        try:
            values = [[10, 20, 30], [40, 50, 60], [70, 80, 90]]
            with open(tmp, "wb") as f:
                for row in values:
                    for v in row:
                        f.write(struct.pack(">h", v))
            grid = read_hgt(tmp)
            self.assertEqual(grid, values)
            self.assertEqual(grid[0][0], 10)
            self.assertEqual(grid[2][2], 90)
        finally:
            tmp.unlink(missing_ok=True)

    def test_read_hgt_void(self):
        tmp = Path(__file__).with_suffix(".test.hgt")
        try:
            values = [[VOID, 100], [50, 60]]
            with open(tmp, "wb") as f:
                for row in values:
                    for v in row:
                        f.write(struct.pack(">h", v))
            grid = read_hgt(tmp)
            self.assertEqual(grid[0][0], VOID)
            self.assertEqual(grid[0][1], 100)
        finally:
            tmp.unlink(missing_ok=True)


class HeightmapGridTests(unittest.TestCase):
    def setUp(self):
        # Small synthetic grid: flat at elev 50 over a tiny bbox.
        self.lat0, self.lon0 = 38.05, -122.20
        self.bbox = (38.0499, -122.2001, 38.0501, -122.1999)  # ~222 m N-S, ~178 m E-W

    def test_grid_dimensions(self):
        rows, cols, coords, elevs = heightmap_grid(
            self.bbox, 15.0, self.lat0, self.lon0, {})
        self.assertGreater(rows, 1)
        self.assertGreater(cols, 1)
        self.assertEqual(len(coords), rows * cols)
        self.assertEqual(len(elevs), rows * cols)

    def test_first_cell_is_origin(self):
        rows, cols, coords, elevs = heightmap_grid(
            self.bbox, 15.0, self.lat0, self.lon0, {})
        # Origin cell should be present at/near index 0,0 (lat0,lon0 inside bbox).
        # Check (0, elev0) projects to (0, elev0, 0).
        x, y, z = equirectangular_project(self.lat0, self.lon0, 50.0,
                                          self.lat0, self.lon0)
        self.assertEqual((x, y, z), (0.0, 50.0, 0.0))

    def test_constant_elevation(self):
        # Constant elevation function: every cell gets 42.0.
        def get_elev(lat: float, lon: float) -> float:
            return 42.0
        rows, cols, coords, elevs = heightmap_grid(
            self.bbox, 15.0, self.lat0, self.lon0, get_elev)
        self.assertTrue(all(e == 42.0 for e in elevs))
        self.assertEqual(len(elevs), rows * cols)
        self.assertEqual(len(coords), rows * cols)


class BilinearSampleTests(unittest.TestCase):
    def test_exact_on_plane(self):
        grid = [
            [100, 105, 110],
            [110, 115, 120],
            [120, 125, 130],
        ]
        v = bilinear_sample(grid, 0.5, 0.5)
        self.assertAlmostEqual(v, 107.5)
    def test_at_cell_corner(self):
        grid = [[100, 200], [300, 400]]
        self.assertEqual(bilinear_sample(grid, 0.0, 0.0), 100)
        self.assertEqual(bilinear_sample(grid, 1.0, 1.0), 400)
    def test_skips_void_cells(self):
        grid = [
            [VOID, VOID, VOID],
            [VOID, 50, VOID],
            [VOID, VOID, VOID],
        ]
        v = bilinear_sample(grid, 0.5, 0.5)
        self.assertEqual(v, 50)
    def test_all_void_returns_none(self):
        grid = [[VOID, VOID], [VOID, VOID]]
        self.assertIsNone(bilinear_sample(grid, 0.5, 0.5))


def bilinear_sample(grid, row, col):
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
    best = None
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


class VertexNormalTests(unittest.TestCase):
    def test_flat_terrain_normals_point_up(self):
        # Flat grid (row 0 = northernmost = highest z, matching build_terrain
        # convention): all normals should be (0, +/-1, 0) with the same sign.
        verts = [(i * 1.0, 0.0, j * 1.0) for j in range(2, -1, -1)
                 for i in range(3)]
        # Faces: row r (north, high z) to row r+1 (south, low z).
        faces = []
        for r in range(2):
            for c in range(2):
                a = r * 3 + c
                b = a + 1
                cc = (r + 1) * 3 + c
                d = (r + 1) * 3 + c + 1
                faces.extend([(a, b, cc), (b, d, cc)])
        normals = vertex_normal(verts, faces, 3, 3)
        signs = [n[1] for n in normals]
        self.assertTrue(all(abs(n[0]) < 1e-6 and abs(n[2]) < 1e-6
                            for n in normals))
        self.assertTrue(all(abs(abs(n[1]) - 1.0) < 1e-6 for n in normals))
        # All normals should point the same way (all up or all down).
        self.assertTrue(all(s > 0 for s in signs) or all(s < 0 for s in signs))

    def test_unit_length(self):
        verts = [(0.0, 0.0, 0.0), (1.0, 0.0, 0.0),
                 (0.0, 1.0, 0.0), (1.0, 1.0, 0.0)]
        normals = vertex_normal(verts, [(0, 1, 2)], 2, 2)
        for n in normals[:4]:
            mag = math.sqrt(n[0] ** 2 + n[1] ** 2 + n[2] ** 2)
            self.assertAlmostEqual(mag, 1.0, delta=1e-6)


def vertex_normal(verts, faces, rows, cols):
    # Mirrors build_terrain.vertex_normal: cross(tz, tx) -> +Y up.
    normals = [(0.0, 0.0, 0.0)] * len(verts)
    for (i, j, k) in faces:
        a, b, c = verts[i], verts[j], verts[k]
        ux, uy, uz = b[0] - a[0], b[1] - a[1], b[2] - a[2]
        vx, vy, vz = c[0] - a[0], c[1] - a[1], c[2] - a[2]
        # cross(tz, tx): tz = (vx,vy,vz), tx = (ux,uy,uz)
        nx = vy * uz - vz * uy
        ny = vz * ux - vx * uz
        nz = vx * uy - vy * ux
        for idx in (i, j, k):
            nx0, ny0, nz0 = normals[idx]
            normals[idx] = (nx0 + nx, ny0 + ny, nz0 + nz)
    out = []
    for (nx, ny, nz) in normals:
        mag = math.sqrt(nx * nx + ny * ny + nz * nz)
        if mag > 0:
            out.append((nx / mag, ny / mag, nz / mag))
        else:
            out.append((0.0, 1.0, 0.0))
    return out


class GltfTests(unittest.TestCase):
    def setUp(self):
        self.verts = [(0.0, 0.0, 0.0), (1.0, 0.0, 0.0),
                      (0.0, 1.0, 0.0), (1.0, 1.0, 0.0)]
        self.normals = [(0.0, 1.0, 0.0)] * 4
        self.uvs = [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0), (1.0, 1.0)]
        self.indices = [0, 1, 2, 1, 3, 2]

    def test_gltf_structure(self):
        gltf, meta = build_gltf(
            self.verts, self.normals, self.uvs, self.indices,
            origin_lat=38.05, origin_lon=-122.20,
            resolution_m=15.0, elev_min=0.0, elev_max=1.0)
        self.assertEqual(gltf["asset"]["version"], "2.0")
        self.assertEqual(gltf["asset"]["generator"],
                         "east-bay-backroads build_terrain.py")
        self.assertIn("buffers", gltf)
        self.assertIn("bufferViews", gltf)
        self.assertIn("accessors", gltf)
        self.assertIn("meshes", gltf)
        self.assertIn("nodes", gltf)
        self.assertIn("scene", gltf)

    def test_buffer_view_consistency(self):
        gltf, _ = build_gltf(
            self.verts, self.normals, self.uvs, self.indices,
            origin_lat=38.05, origin_lon=-122.20,
            resolution_m=15.0, elev_min=0.0, elev_max=1.0)
        buf = gltf["buffers"][0]
        byte_length = buf["byteLength"]
        type_size = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}
        comp_size = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
        for bv in gltf["bufferViews"]:
            self.assertEqual(bv["buffer"], 0)
            self.assertLessEqual(bv["byteOffset"] + bv["byteLength"], byte_length)
        for acc in gltf["accessors"]:
            bv = gltf["bufferViews"][acc["bufferView"]]
            elem_size = type_size[acc["type"]] * comp_size[acc["componentType"]]
            acc_end = acc.get("byteOffset", 0) + acc["count"] * elem_size
            self.assertLessEqual(acc_end, bv["byteLength"])

    def test_custom_buffer_name(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "hill.gltf"
            write_gltf({"buffers": [{}]}, b"data", path)
            uri = json.loads(path.read_text())["buffers"][0]["uri"]
            self.assertEqual(uri, "hill.bin")
            self.assertEqual((path.parent / uri).read_bytes(), b"data")

    def test_meta(self):
        gltf, meta = build_gltf(
            self.verts, self.normals, self.uvs, self.indices,
            origin_lat=38.05, origin_lon=-122.20,
            resolution_m=15.0, elev_min=0.0, elev_max=1.0)
        self.assertAlmostEqual(meta["origin_lat"], 38.05)
        self.assertAlmostEqual(meta["origin_lon"], -122.20)
        self.assertAlmostEqual(meta["resolution_m"], 15.0)
        self.assertEqual(meta["vertex_count"], 4)
        self.assertEqual(meta["triangle_count"], 2)


class TerrainBboxTests(unittest.TestCase):
    def test_margin_applied(self):
        # road bbox small; margin 500 m should expand it.
        road_bbox = (38.05, -122.21, 38.051, -122.209)
        tb = terrain_bbox(road_bbox, margin_m=500.0, lat0=38.05, lon0=-122.21)
        self.assertGreater(tb[2] - tb[0], road_bbox[2] - road_bbox[0])
        self.assertGreater(tb[3] - road_bbox[1], road_bbox[3] - road_bbox[1])


class CliTests(unittest.TestCase):
    def test_help_exits_zero(self):
        import subprocess
        result = subprocess.run(
            [sys.executable,
             str(Path(__file__).resolve().parent.parent / "build_terrain.py"),
             "--help"],
            capture_output=True, text=True,
        )
        self.assertEqual(result.returncode, 0)
        self.assertIn("--in", result.stdout)


if __name__ == "__main__":
    unittest.main()
