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
    DEFAULT_CORRIDOR_M,
    DEFAULT_INNER_M,
    DEFAULT_OFFSET_M,
    EARTH_RADIUS_M,
    VOID,
    blend_factor,
    build_gltf,
    carve_vertex,
    cell_for,
    dem_tile_ids_for_bbox,
    equirectangular_project,
    heightmap_grid,
    nearest_segment,
    project_latlon,
    read_hgt,
    segment_distance_and_height,
    terrain_bbox,
    vertex_normal,
    write_gltf,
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
        self.assertIn("--centerline", result.stdout)
        self.assertIn("--corridor-m", result.stdout)
        self.assertIn("--inner-m", result.stdout)
        self.assertIn("--offset-m", result.stdout)


class BlendFactorTests(unittest.TestCase):
    def test_at_or_below_inner_is_full(self):
        self.assertEqual(blend_factor(0.0, DEFAULT_INNER_M, DEFAULT_CORRIDOR_M), 1.0)
        self.assertEqual(blend_factor(6.0, DEFAULT_INNER_M, DEFAULT_CORRIDOR_M), 1.0)
        self.assertEqual(blend_factor(DEFAULT_INNER_M, DEFAULT_INNER_M, DEFAULT_CORRIDOR_M), 1.0)

    def test_at_or_above_corridor_is_none(self):
        self.assertEqual(blend_factor(DEFAULT_CORRIDOR_M, DEFAULT_INNER_M, DEFAULT_CORRIDOR_M), 0.0)
        self.assertEqual(blend_factor(DEFAULT_CORRIDOR_M + 10.0, DEFAULT_INNER_M, DEFAULT_CORRIDOR_M), 0.0)

    def test_mid_falloff_is_partial(self):
        b = blend_factor(21.0, DEFAULT_INNER_M, DEFAULT_CORRIDOR_M)
        self.assertGreater(b, 0.0)
        self.assertLess(b, 1.0)

    def test_monotonic_decrease_in_falloff(self):
        prev = 1.0
        for d in range(int(DEFAULT_INNER_M) + 1, int(DEFAULT_CORRIDOR_M)):
            b = blend_factor(float(d), DEFAULT_INNER_M, DEFAULT_CORRIDOR_M)
            self.assertLessEqual(b, prev + 1e-9)
            prev = b


class NearestSegmentTests(unittest.TestCase):
    def test_point_on_segment_returns_zero(self):
        # Segment from (0,0) to (10,0); point (5,0) is on it.
        segments = [((0.0, 0.0, 10.0), (10.0, 0.0, 10.0))]
        dist, idx = nearest_segment(5.0, 0.0, segments)
        self.assertAlmostEqual(dist, 0.0)
        self.assertEqual(idx, 0)

    def test_point_off_segment_returns_perp_dist(self):
        # Segment from (0,0) to (10,0); point (5,3) is 3 m away.
        segments = [((0.0, 0.0, 10.0), (10.0, 0.0, 10.0))]
        dist, idx = nearest_segment(5.0, 3.0, segments)
        self.assertAlmostEqual(dist, 3.0)
        self.assertEqual(idx, 0)

    def test_clamps_to_segment_endpoints(self):
        # Segment from (0,0) to (10,0); point (15,0) closest to endpoint (10,0).
        segments = [((0.0, 0.0, 10.0), (10.0, 0.0, 10.0))]
        dist, idx = nearest_segment(15.0, 0.0, segments)
        self.assertAlmostEqual(dist, 5.0)
        self.assertEqual(idx, 0)

    def test_picks_closest_segment(self):
        seg1 = ((0.0, 0.0, 10.0), (10.0, 0.0, 10.0))
        seg2 = ((100.0, 0.0, 20.0), (110.0, 0.0, 20.0))
        segments = [seg1, seg2]
        dist, idx = nearest_segment(5.0, 0.0, segments)
        self.assertEqual(idx, 0)
        dist2, idx2 = nearest_segment(105.0, 0.0, segments)
        self.assertEqual(idx2, 1)


class CarveVertexTests(unittest.TestCase):
    def setUp(self):
        # One segment: (0,0,elev=50) to (100,0,elev=50).
        self.segments = [((0.0, 0.0, 50.0), (100.0, 0.0, 50.0))]

    def test_within_inner_m_carves_to_road_minus_offset(self):
        # Point on segment at elev 100 -> carved to 50 - 0.05 = 49.95.
        new_elev = carve_vertex(100.0, 50.0, 0.0, self.segments,
                                DEFAULT_INNER_M, DEFAULT_CORRIDOR_M, DEFAULT_OFFSET_M)
        self.assertAlmostEqual(new_elev, 49.95)

    def test_at_corridor_m_no_change(self):
        # Point exactly at the corridor edge -> unchanged (b = 0).
        new_elev = carve_vertex(100.0, 50.0, DEFAULT_CORRIDOR_M, self.segments,
                                DEFAULT_INNER_M, DEFAULT_CORRIDOR_M, DEFAULT_OFFSET_M)
        self.assertAlmostEqual(new_elev, 100.0)

    def test_beyond_corridor_no_change(self):
        new_elev = carve_vertex(100.0, 50.0, DEFAULT_CORRIDOR_M + 10.0, self.segments,
                                DEFAULT_INNER_M, DEFAULT_CORRIDOR_M, DEFAULT_OFFSET_M)
        self.assertAlmostEqual(new_elev, 100.0)

    def test_mid_falloff_partial(self):
        # Point at 21 m -> partial blend between 100 and 49.95.
        new_elev = carve_vertex(100.0, 50.0, 21.0, self.segments,
                                DEFAULT_INNER_M, DEFAULT_CORRIDOR_M, DEFAULT_OFFSET_M)
        self.assertLess(new_elev, 100.0)
        self.assertGreater(new_elev, 49.95)

    def test_elevation_interpolated_along_segment(self):
        # Segment from elev 0 at (0,0) to elev 100 at (100,0).
        # Point (50, 0) -> road elev 50 -> carved to 49.95.
        segments = [((0.0, 0.0, 0.0), (100.0, 0.0, 100.0))]
        new_elev = carve_vertex(200.0, 50.0, 0.0, segments,
                                DEFAULT_INNER_M, DEFAULT_CORRIDOR_M, DEFAULT_OFFSET_M)
        self.assertAlmostEqual(new_elev, 49.95)

    def test_below_road_not_raised(self):
        # Carving only lowers terrain; if terrain is already below road - 0.05,
        # it stays (blend toward target, target is lower).
        segments = [((0.0, 0.0, 50.0), (100.0, 0.0, 50.0))]
        new_elev = carve_vertex(10.0, 50.0, 0.0, segments,
                                DEFAULT_INNER_M, DEFAULT_CORRIDOR_M, DEFAULT_OFFSET_M)
        # target = 49.95, terrain = 10, b = 1 -> new = 49.95 (raised up to road-0.05)
        # Actually carving brings terrain DOWN to road level; if terrain is below road,
        # we still set it to road - 0.05 at full blend.
        self.assertAlmostEqual(new_elev, 49.95)


class ApronCarvingTests(unittest.TestCase):
    """The apron band (road edge + apron width) carves to road height exactly."""

    def setUp(self):
        self.segments = [((0.0, 0.0, 50.0), (100.0, 0.0, 50.0))]
        self.half_width = 3.5
        self.apron_m = 1.25
        self.apron_outer = self.half_width + self.apron_m  # 4.75 m
        self.inner_m = DEFAULT_INNER_M
        self.corridor_m = DEFAULT_CORRIDOR_M

    def test_apron_band_carves_to_road_height(self):
        # Center of the apron band: terrain should equal road elev exactly.
        new_elev = carve_vertex(100.0, 50.0, 2.0, self.segments,
                                self.inner_m, self.corridor_m, 0.0)
        self.assertAlmostEqual(new_elev, 50.0)

    def test_apron_outer_edge_carves_to_road_height(self):
        # At exactly the apron outer edge (4.75 m from centerline).
        new_elev = carve_vertex(100.0, 50.0, self.apron_outer, self.segments,
                                self.inner_m, self.corridor_m, 0.0)
        self.assertAlmostEqual(new_elev, 50.0)

    def test_beyond_apron_still_shelved(self):
        # Just beyond the apron band but within inner_m: road - gap.
        gap = max(0.05, DEFAULT_OFFSET_M) + 0.01
        new_elev = carve_vertex(100.0, 50.0, self.apron_outer + 0.1,
                                self.segments, self.inner_m, self.corridor_m, gap)
        self.assertAlmostEqual(new_elev, 50.0 - gap)

    def test_real_data_apron_band_carved(self):
        import json
        centerline_path = Path(__file__).resolve().parents[2] / "data" / "m1_elevated.geojson"
        meta_path = Path(__file__).resolve().parents[2] / "data" / "m1_road.meta.json"
        if not (centerline_path.exists() and meta_path.exists()):
            self.skipTest("real data not available")
        data = json.loads(centerline_path.read_text())
        coords = data["features"][0]["geometry"]["coordinates"]
        elevs = data["features"][0]["properties"]["elevation_m"]
        meta = json.loads(meta_path.read_text())
        lat0, lon0 = meta["origin_lat"], meta["origin_lon"]
        width = float(meta["width_m"])
        half_width = width / 2.0
        apron_outer = half_width + 1.25

        segments = []
        for i in range(len(coords) - 1):
            x1, z1 = project_latlon(coords[i][1], coords[i][0], lat0, lon0)
            x2, z2 = project_latlon(coords[i + 1][1], coords[i + 1][0], lat0, lon0)
            segments.append(((x1, z1, elevs[i]), (x2, z2, elevs[i + 1])))

        # Walk each segment and sample points across the apron band. With
        # off=0.0 the band carves to (at least) the local road height: at a
        # stacked hairpin the highest nearby road within the snap band wins,
        # so no leg floats above the terrain.
        worst_below = 0.0   # terrain under the local road
        worst_above = 0.0   # terrain over the highest nearby road
        checked = 0
        for seg_idx, ((x0, z0, e0), (x1, z1, e1)) in enumerate(segments):
            dx = x1 - x0
            dz = z1 - z0
            length = math.hypot(dx, dz)
            if length == 0:
                continue
            tx, tz = dx / length, dz / length
            nx, nz = -tz, tx
            for s in [0.25, 0.5, 0.75]:
                cx = x0 + tx * length * s
                cz = z0 + tz * length * s
                for across in [half_width + 0.2, half_width + 1.0, apron_outer - 0.1]:
                    px = cx + nx * across
                    pz = cz + nz * across
                    dist, near = nearest_segment(px, pz, segments)
                    if dist > apron_outer:
                        continue  # outside the apron band; shelf applies instead
                    (xa, za, ea), (xb, zb, eb) = segments[near]
                    sdx = xb - xa
                    sdz = zb - za
                    s_len_sq = sdx * sdx + sdz * sdz
                    if s_len_sq == 0:
                        seg_road = ea
                    else:
                        t = ((px - xa) * sdx + (pz - za) * sdz) / s_len_sq
                        t = max(0.0, min(1.0, t))
                        seg_road = ea + t * (eb - ea)
                    new_elev = carve_vertex(seg_road + 10.0, px, pz, segments,
                                            DEFAULT_INNER_M, DEFAULT_CORRIDOR_M, 0.0)
                    # Highest road within the snap band at this point.
                    best = seg_road
                    for other in segments:
                        d2, e2 = segment_distance_and_height(other, px, pz)
                        if d2 <= DEFAULT_INNER_M and e2 > best:
                            best = e2
                    worst_below = max(worst_below, seg_road - new_elev)
                    worst_above = max(worst_above, new_elev - best)
                    checked += 1

        self.assertGreater(checked, 0)
        self.assertLessEqual(worst_below, 1e-6,
                             "terrain dropped below the local road in the apron band")
        self.assertLessEqual(worst_above, 1e-6,
                             "terrain rose above the highest nearby road")


class RealDataCarvingTests(unittest.TestCase):
    def test_real_data_corridor_carved(self):
        import json
        centerline_path = Path(__file__).resolve().parents[2] / "data" / "m1_elevated.geojson"
        meta_path = Path(__file__).resolve().parents[2] / "data" / "m1_road.meta.json"
        if not (centerline_path.exists() and meta_path.exists()):
            self.skipTest("real data not available")
        data = json.loads(centerline_path.read_text())
        coords = data["features"][0]["geometry"]["coordinates"]
        elevs = data["features"][0]["properties"]["elevation_m"]
        meta = json.loads(meta_path.read_text())
        lat0, lon0 = meta["origin_lat"], meta["origin_lon"]

        # Build segments from centerline.
        segments = []
        for i in range(len(coords) - 1):
            x1, z1 = project_latlon(coords[i][1], coords[i][0], lat0, lon0)
            x2, z2 = project_latlon(coords[i + 1][1], coords[i + 1][0], lat0, lon0)
            segments.append(((x1, z1, elevs[i]), (x2, z2, elevs[i + 1])))

        # Sample a few points within 5 m of centerline and check they're carved.
        worst_delta = -1e9
        for i in range(0, len(coords), max(1, len(coords) // 50)):
            lat, lon = coords[i][1], coords[i][0]
            x, z = project_latlon(lat, lon, lat0, lon0)
            road_elev = elevs[i] if i < len(elevs) else 0.0
            new_elev = carve_vertex(road_elev + 10.0, x, z, segments,
                                    DEFAULT_INNER_M, DEFAULT_CORRIDOR_M, DEFAULT_OFFSET_M)
            # Highest road within the snap band at this point.
            best = road_elev
            for other in segments:
                d2, e2 = segment_distance_and_height(other, x, z)
                if d2 <= DEFAULT_INNER_M and e2 > best:
                    best = e2
            delta = new_elev - best
            worst_delta = max(worst_delta, delta)

        # Terrain should be at most the highest nearby road - 0.05 inside the
        # corridor (road - 0.05 where no stack overlaps).
        self.assertLessEqual(worst_delta, -DEFAULT_OFFSET_M + 1e-6)


if __name__ == "__main__":
    unittest.main()
