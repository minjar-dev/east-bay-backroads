"""Unit tests for tools/fetch_road.py (M1 step 1).

Written from docs/m1-one-road.md before the implementation. No network:
all fixtures are synthetic Overpass-like responses.
"""

import json
import subprocess
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from fetch_road import (  # noqa: E402
    build_feature,
    build_overpass_query,
    bounding_box,
    candidate_ways,
    choose_longest,
    dist_m,
    haversine,
    is_drivable,
    matches_name,
    polyline_length_m,
    snap_stitch,
    split_elements,
    stitch_ways,
    way_coords,
)

TOOLS_DIR = Path(__file__).resolve().parent.parent
FETCH_ROAD = TOOLS_DIR / "fetch_road.py"


def way(wid, nodes, tags=None):
    return {"type": "way", "id": wid, "nodes": nodes, "tags": tags or {}}


def node(nid, lat, lon):
    return {"type": "node", "id": nid, "lat": lat, "lon": lon}


class HaversineTests(unittest.TestCase):
    def test_same_point_is_zero(self):
        self.assertEqual(haversine(38.056, -122.213, 38.056, -122.213), 0.0)

    def test_equator_degree_longitude_approx_111_km(self):
        # One degree of longitude at the equator is ~111.195 km.
        m = haversine(0.0, 0.0, 0.0, 1.0)
        self.assertGreater(m, 110_000)
        self.assertLess(m, 112_000)

    def test_symmetric(self):
        a = haversine(38.056, -122.213, 38.036, -122.177)
        b = haversine(38.036, -122.177, 38.056, -122.213)
        self.assertAlmostEqual(a, b)

    def test_positive(self):
        self.assertGreater(haversine(0, 0, 1, 0), 0)


class PolylineLengthTests(unittest.TestCase):
    def test_empty_and_single(self):
        self.assertEqual(polyline_length_m([]), 0.0)
        self.assertEqual(polyline_length_m([(0.0, 0.0)]), 0.0)

    def test_known_segment(self):
        # Two points one degree apart on the equator.
        m = polyline_length_m([(0.0, 0.0), (0.0, 1.0)])
        self.assertGreater(m, 110_000)
        self.assertLess(m, 112_000)


class DistanceTests(unittest.TestCase):
    def test_same_point_is_zero(self):
        self.assertEqual(dist_m((0.0, 0.0), (0.0, 0.0)), 0.0)

    def test_equator_degree_longitude_approx_111_km(self):
        m = dist_m((0.0, 0.0), (0.0, 1.0))
        self.assertGreater(m, 110_000)
        self.assertLess(m, 112_000)

    def test_symmetric(self):
        self.assertAlmostEqual(
            dist_m((38.0, -122.0), (38.1, -122.1)),
            dist_m((38.1, -122.1), (38.0, -122.0)),
        )


class BoundingBoxTests(unittest.TestCase):
    def test_contains_all_points(self):
        pts = [(0.0, 0.0), (1.0, 2.0), (-1.0, -2.0)]
        box = bounding_box(pts)
        self.assertEqual(box["min_lat"], -1.0)
        self.assertEqual(box["min_lon"], -2.0)
        self.assertEqual(box["max_lat"], 1.0)
        self.assertEqual(box["max_lon"], 2.0)

    def test_single_point(self):
        box = bounding_box([(38.0, -122.0)])
        self.assertEqual(box, {
            "min_lat": 38.0, "min_lon": -122.0,
            "max_lat": 38.0, "max_lon": -122.0,
        })


class DrivableFilterTests(unittest.TestCase):
    def test_drivable_highways_kept(self):
        for hw in ("secondary", "tertiary", "residential", "unclassified",
                   "road", "service", "primary"):
            self.assertTrue(is_drivable({"highway": hw}))

    def test_non_drivable_dropped(self):
        for hw in ("path", "footway", "cycleway", "bridleway", "track",
                   "steps", "pedestrian", "corridor"):
            self.assertFalse(is_drivable({"highway": hw}))

    def test_missing_highway_dropped(self):
        self.assertFalse(is_drivable({"name": "X"}))
        self.assertFalse(is_drivable({}))


class NameMatchTests(unittest.TestCase):
    def test_case_insensitive_exact(self):
        self.assertTrue(matches_name({"name": "Carquinez Scenic Drive"},
                                     ["Carquinez Scenic Drive"]))
        self.assertTrue(matches_name({"name": "CARQUINEZ SCENIC DRIVE"},
                                     ["carquinez scenic drive"]))

    def test_no_name(self):
        self.assertFalse(matches_name({}, ["McEwen Road"]))

    def test_other_name(self):
        self.assertFalse(matches_name({"name": "Pomona St"},
                                      ["Carquinez Scenic Drive"]))


class OverpassQueryTests(unittest.TestCase):
    def test_query_order(self):
        q = build_overpass_query(38.0, -122.3, 38.1, -122.0)
        self.assertIn("38.0,-122.3,38.1,-122.0", q)  # south,west,north,east
        self.assertIn('"highway"', q)
        self.assertIn("out;", q)


class SplitElementsTests(unittest.TestCase):
    def test_splits_nodes_and_ways(self):
        els = [node(1, 38.0, -122.0), way(10, [1]), node(2, 38.1, -122.1)]
        nodes, ways = split_elements(els)
        self.assertEqual(nodes, {1: (38.0, -122.0), 2: (38.1, -122.1)})
        self.assertEqual(len(ways), 1)
        self.assertEqual(ways[0]["id"], 10)


class WayCoordsTests(unittest.TestCase):
    def test_resolves_node_coords(self):
        nodes = {1: (38.0, -122.0), 2: (38.1, -122.1), 3: (38.2, -122.2)}
        self.assertEqual(way_coords(way(10, [1, 2, 3]), nodes),
                         [(38.0, -122.0), (38.1, -122.1), (38.2, -122.2)])

    def test_missing_node_returns_none(self):
        self.assertIsNone(way_coords(way(10, [1, 99]), {1: (38.0, -122.0)}))

    def test_single_node_returns_none(self):
        self.assertIsNone(way_coords(way(10, [1]), {1: (38.0, -122.0)}))


class CandidateWaysTests(unittest.TestCase):
    def test_filters_by_drivable_and_name(self):
        els = [
            node(1, 38.0, -122.0), node(2, 38.1, -122.1),
            node(3, 38.2, -122.2), node(4, 38.3, -122.3),
            way(10, [1, 2], {"highway": "secondary", "name": "McEwen Road"}),
            way(11, [3, 4], {"highway": "path", "name": "McEwen Road"}),
            way(12, [1, 2], {"highway": "secondary", "name": "Other Rd"}),
        ]
        _, coords = candidate_ways(els, ["McEwen Road"])
        self.assertEqual(len(coords), 1)
        self.assertEqual(coords[0], [(38.0, -122.0), (38.1, -122.1)])


class StitchingTests(unittest.TestCase):
    def test_simple_chain(self):
        chains = stitch_ways([
            [(0.0, 0.0), (0.0, 1.0)],
            [(0.0, 1.0), (0.0, 2.0)],
        ])
        self.assertEqual(len(chains), 1)
        self.assertEqual(chains[0], [(0.0, 0.0), (0.0, 1.0), (0.0, 2.0)])

    def test_reversed_way_stitched(self):
        # Second way must be reversed to join at shared endpoint (0.0, 1.0).
        chains = stitch_ways([
            [(0.0, 0.0), (0.0, 1.0)],
            [(0.0, 2.0), (0.0, 1.0)],  # reversed
        ])
        self.assertEqual(len(chains), 1)
        self.assertEqual(chains[0], [(0.0, 0.0), (0.0, 1.0), (0.0, 2.0)])

    def test_join_node_deduplicated(self):
        chains = stitch_ways([
            [(0.0, 0.0), (1.0, 1.0)],
            [(1.0, 1.0), (2.0, 2.0)],
            [(2.0, 2.0), (3.0, 3.0)],
        ])
        self.assertEqual(len(chains), 1)
        self.assertEqual(chains[0], [(0.0, 0.0), (1.0, 1.0), (2.0, 2.0), (3.0, 3.0)])

    def test_unchainable_stays_separate(self):
        chains = stitch_ways([
            [(0.0, 0.0), (0.0, 1.0)],
            [(2.0, 2.0), (2.0, 3.0)],
        ])
        self.assertEqual(len(chains), 2)


class LongestChainTests(unittest.TestCase):
    def test_picks_longest_by_length_not_points(self):
        # Long chain has fewer points but more meters than a dense short one.
        short_dense = [(0.0, i * 0.000001) for i in range(50)]  # ~5 mm total
        long_sparse = [(0.0, 0.0), (0.0, 1.0)]  # ~111 km
        best, leftovers = choose_longest([short_dense, long_sparse])
        self.assertEqual(best, long_sparse)
        self.assertEqual(len(leftovers), 1)

    def test_picks_longest(self):
        best, leftovers = choose_longest([
            [(0.0, 0.0)],
            [(0.0, 0.0), (0.0, 1.0), (0.0, 2.0)],
            [(0.0, 0.0), (0.0, 1.0)],
        ])
        self.assertEqual(best, [(0.0, 0.0), (0.0, 1.0), (0.0, 2.0)])
        self.assertEqual(len(leftovers), 2)

    def test_empty(self):
        self.assertEqual(choose_longest([]), ([], []))


class SnapStitchTests(unittest.TestCase):
    def _five_meters(self):
        return 5.0 / 111_000.0

    def test_bridges_close_endpoints(self):
        dlat = self._five_meters()
        # First chain ends at (0, 0.001); second starts ~5 m away.
        chains = [
            [(0.0, 0.0), (0.0, 0.001)],
            [(0.0, 0.001 + dlat), (0.0, 0.002)],
        ]
        result, bridges = snap_stitch(chains, tolerance_m=10.0)
        self.assertEqual(bridges, 1)
        self.assertEqual(len(result), 1)
        self.assertEqual(result[0], [
            (0.0, 0.0), (0.0, 0.001),
            (0.0, 0.001 + dlat), (0.0, 0.002),
        ])

    def test_tolerance_too_small_stays_separate(self):
        dlat = self._five_meters()
        chains = [
            [(0.0, 0.0), (0.0, 0.001)],
            [(0.0, 0.001 + dlat), (0.0, 0.002)],
        ]
        result, bridges = snap_stitch(chains, tolerance_m=1.0)
        self.assertEqual(bridges, 0)
        self.assertEqual(len(result), 2)

    def test_reverses_to_bridge(self):
        dlat = self._five_meters()
        # Second chain must be reversed: its end is ~5 m from first chain's end.
        chains = [
            [(0.0, 0.0), (0.0, 0.001)],
            [(0.0, 0.002), (0.0, 0.001 + dlat)],
        ]
        result, bridges = snap_stitch(chains, tolerance_m=10.0)
        self.assertEqual(bridges, 1)
        self.assertEqual(len(result), 1)
        self.assertEqual(result[0], [
            (0.0, 0.0), (0.0, 0.001),
            (0.0, 0.001 + dlat), (0.0, 0.002),
        ])

    def test_single_chain_no_bridges(self):
        result, bridges = snap_stitch([[(0.0, 0.0), (0.0, 0.001)]])
        self.assertEqual(bridges, 0)
        self.assertEqual(len(result), 1)


class GeoJSONTests(unittest.TestCase):
    def test_feature_structure(self):
        coords = [(38.0, -122.0), (38.1, -122.1)]
        box = bounding_box(coords)
        fc = build_feature(coords, ["McEwen Road"], box)
        self.assertEqual(fc["type"], "FeatureCollection")
        self.assertEqual(len(fc["features"]), 1)
        feat = fc["features"][0]
        self.assertEqual(feat["geometry"]["type"], "LineString")
        self.assertEqual(feat["geometry"]["coordinates"],
                         [[-122.0, 38.0], [-122.1, 38.1]])
        props = feat["properties"]
        self.assertEqual(props["roads"], ["McEwen Road"])
        self.assertEqual(props["attribution"], "© OpenStreetMap contributors")
        self.assertEqual(props["point_count"], 2)
        self.assertGreater(props["length_km"], 0)
        self.assertEqual(props["bbox"], box)


class CLITests(unittest.TestCase):
    def test_help_exits_zero(self):
        result = subprocess.run([sys.executable, str(FETCH_ROAD), "--help"],
                                capture_output=True, text=True)
        self.assertEqual(result.returncode, 0)
        self.assertIn("--bbox", result.stdout)

    def test_missing_args_exits_nonzero(self):
        result = subprocess.run([sys.executable, str(FETCH_ROAD)],
                                capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)


if __name__ == "__main__":
    unittest.main()
