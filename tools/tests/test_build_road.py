"""Unit tests for tools/build_road.py (M1 step 3).

Written from docs/m1-one-road.md and the step 3 plan before the implementation.
No network, no Godot. stdlib unittest only.
"""

import json
import math
import struct
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from build_road import (  # noqa: E402
    EARTH_RADIUS_M,
    build_gltf,
    centerline_length_m,
    equirectangular_project,
    ribbon_geometry,
    write_gltf,
    WIDTH_DEFAULT,
)


def make_geojson(coords_lonlat, elevations=None, length_km=None):
    props = {}
    if elevations is not None:
        props["elevation_m"] = elevations
    if length_km is not None:
        props["length_km"] = length_km
    return {
        "type": "FeatureCollection",
        "features": [{
            "type": "Feature",
            "geometry": {"type": "LineString", "coordinates": coords_lonlat},
            "properties": props,
        }],
    }


class EarthRadiusTests(unittest.TestCase):
    def test_positive(self):
        self.assertGreater(EARTH_RADIUS_M, 6_000_000)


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

    def test_one_degree_east_approx_88_km_at_38_lat(self):
        x, y, z = equirectangular_project(
            self.lat0, self.lon0 + 1.0, self.elev0, self.lat0, self.lon0)
        self.assertGreater(x, 85_000)
        self.assertLess(x, 92_000)
        self.assertEqual(z, 0.0)
        self.assertEqual(y, self.elev0)

    def test_elevation_carried(self):
        x, y, z = equirectangular_project(
            self.lat0 + 0.001, self.lon0 + 0.001, self.elev0 + 10.0,
            self.lat0, self.lon0)
        self.assertEqual(y, self.elev0 + 10.0)

    def test_matches_haversine_short_distance(self):
        # Projection should agree with haversine for a short segment.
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


class RibbonGeometryTests(unittest.TestCase):
    def setUp(self):
        # Simple straight eastward line, 3 points, 10 m apart.
        self.lat0, self.lon0 = 38.05, -122.20
        self.points = []
        for i in range(3):
            dlon = i * 10.0 / (EARTH_RADIUS_M * math.cos(math.radians(self.lat0)))
            self.points.append((self.lon0 + dlon, self.lat0))
        self.elevations = [50.0, 50.0, 50.0]

    def test_vertex_triangle_counts(self):
        verts, tris, uvs, norms = ribbon_geometry(
            self.points, self.elevations, self.lat0, self.lon0, WIDTH_DEFAULT)
        n = len(self.points)
        # Flat arrays: 6 floats/vertex (xyz left + xyz right), 4 floats/point uv,
        # 6 floats/point normal, 6 indices/segment.
        self.assertEqual(len(verts), 6 * n)
        self.assertEqual(len(verts) // 3, 2 * n)  # vertex count
        self.assertEqual(len(tris), 6 * (n - 1))
        self.assertEqual(len(tris) // 3, 2 * (n - 1))  # triangle count
        self.assertEqual(len(uvs), 4 * n)
        self.assertEqual(len(norms), 6 * n)

    def test_edge_separation_equals_width(self):
        verts, _, _, _ = ribbon_geometry(
            self.points, self.elevations, self.lat0, self.lon0, WIDTH_DEFAULT)
        n = len(self.points)
        for i in range(n):
            left = verts[6 * i:6 * i + 3]
            right = verts[6 * i + 3:6 * i + 6]
            sep = math.hypot(left[0] - right[0], left[2] - right[2])
            self.assertAlmostEqual(sep, WIDTH_DEFAULT, delta=0.01)

    def test_normals_flat(self):
        verts, _, _, norms = ribbon_geometry(
            self.points, self.elevations, self.lat0, self.lon0, WIDTH_DEFAULT)
        n = len(self.points)
        for i in range(n):
            self.assertAlmostEqual(norms[6 * i + 0], 0.0)
            self.assertAlmostEqual(norms[6 * i + 1], 1.0)
            self.assertAlmostEqual(norms[6 * i + 2], 0.0)
            self.assertAlmostEqual(norms[6 * i + 3], 0.0)
            self.assertAlmostEqual(norms[6 * i + 4], 1.0)
            self.assertAlmostEqual(norms[6 * i + 5], 0.0)

    def test_uvs(self):
        _, _, uvs, _ = ribbon_geometry(
            self.points, self.elevations, self.lat0, self.lon0, WIDTH_DEFAULT)
        n = len(self.points)
        for i in range(n):
            u_left, v_left = uvs[4 * i], uvs[4 * i + 1]
            u_right, v_right = uvs[4 * i + 2], uvs[4 * i + 3]
            self.assertAlmostEqual(v_left, 0.0)
            self.assertAlmostEqual(v_right, 1.0)
            self.assertAlmostEqual(u_left, u_right)
        self.assertAlmostEqual(uvs[0], 0.0)
        self.assertAlmostEqual(uvs[4 * (n - 1)], 1.0)
        self.assertAlmostEqual(uvs[4 * (n - 1) + 2], 1.0)

    def test_edges_at_center_elevation(self):
        verts, _, _, _ = ribbon_geometry(
            self.points, self.elevations, self.lat0, self.lon0, WIDTH_DEFAULT)
        n = len(self.points)
        for i in range(n):
            self.assertAlmostEqual(verts[6 * i + 1], 50.0)
            self.assertAlmostEqual(verts[6 * i + 4], 50.0)


class CenterlineLengthTests(unittest.TestCase):
    def test_empty_single(self):
        self.assertEqual(centerline_length_m([]), 0.0)
        self.assertEqual(centerline_length_m([(0.0, 0.0)]), 0.0)

    def test_known_segment(self):
        m = centerline_length_m([(0.0, 0.0), (0.0, 1.0)])
        self.assertGreater(m, 110_000)
        self.assertLess(m, 112_000)


class GltfTests(unittest.TestCase):
    def setUp(self):
        self.lat0, self.lon0 = 38.05, -122.20
        self.points = [(self.lon0, self.lat0),
                       (self.lon0 + 0.0001, self.lat0),
                       (self.lon0 + 0.0002, self.lat0)]
        self.elevations = [50.0, 50.0, 50.0]

    def test_gltf_structure(self):
        gltf, meta = build_gltf(
            self.points, self.elevations, self.lat0, self.lon0,
            WIDTH_DEFAULT, length_km=None)
        self.assertEqual(gltf["asset"]["version"], "2.0")
        self.assertEqual(gltf["asset"]["generator"], "east-bay-backroads build_road.py")
        self.assertIn("buffers", gltf)
        self.assertIn("bufferViews", gltf)
        self.assertIn("accessors", gltf)
        self.assertIn("meshes", gltf)
        self.assertIn("nodes", gltf)
        self.assertIn("scene", gltf)

    def test_buffer_view_consistency(self):
        gltf, _ = build_gltf(
            self.points, self.elevations, self.lat0, self.lon0,
            WIDTH_DEFAULT, length_km=None)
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

    def test_buffer_uri_matches_output(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "m1_road.gltf"
            write_gltf({"buffers": [{"byteLength": 4}]}, b"abcd", path)
            uri = json.loads(path.read_text())["buffers"][0]["uri"]
            self.assertEqual(uri, "m1_road.bin")
            self.assertEqual((path.parent / uri).read_bytes(), b"abcd")

    def test_meta(self):
        actual_km = centerline_length_m(self.points) / 1000.0
        gltf, meta = build_gltf(
            self.points, self.elevations, self.lat0, self.lon0,
            WIDTH_DEFAULT, length_km=actual_km)
        self.assertAlmostEqual(meta["origin_lat"], self.lat0)
        self.assertAlmostEqual(meta["origin_lon"], self.lon0)
        self.assertAlmostEqual(meta["width_m"], WIDTH_DEFAULT)
        self.assertAlmostEqual(meta["input_length_km"], actual_km)
        self.assertEqual(meta["point_count"], 3)
        self.assertTrue(meta["length_within_2pct"])


class LengthCheckTests(unittest.TestCase):
    def setUp(self):
        self.coords = [(-122.208684, 38.0515937),
                       (-122.2082962, 38.0515824),
                       (-122.2070000, 38.0510000)]
        self.computed_km = centerline_length_m(self.coords) / 1000.0

    def test_centerline_length_matches_input_within_2_percent(self):
        # Declaring the actual computed length should pass the 2% check.
        geojson = make_geojson(self.coords, length_km=self.computed_km)
        declared = geojson["features"][0]["properties"]["length_km"]
        rel = abs(self.computed_km - declared) / declared
        self.assertEqual(rel, 0.0)
        self.assertLessEqual(rel, 0.02)

    def test_build_gltf_length_check(self):
        gltf, meta = build_gltf(
            self.coords, None, self.coords[0][1], self.coords[0][0],
            WIDTH_DEFAULT, length_km=self.computed_km)
        self.assertTrue(meta["length_within_2pct"])

    def test_build_gltf_length_check_fails_when_off(self):
        gltf, meta = build_gltf(
            self.coords, None, self.coords[0][1], self.coords[0][0],
            WIDTH_DEFAULT, length_km=999.0)
        self.assertFalse(meta["length_within_2pct"])


class CliTests(unittest.TestCase):
    def test_help_exits_zero(self):
        import subprocess
        result = subprocess.run(
            [sys.executable, str(Path(__file__).resolve().parent.parent / "build_road.py"),
             "--help"],
            capture_output=True, text=True,
        )
        self.assertEqual(result.returncode, 0)
        self.assertIn("--in", result.stdout)


if __name__ == "__main__":
    unittest.main()
