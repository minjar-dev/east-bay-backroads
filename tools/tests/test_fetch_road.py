"""Unit tests for tools/fetch_road.py (M1 step 1c — graph routing).

Written from docs/m1-one-road.md and the 1c plan before the implementation.
No network: all fixtures are synthetic graphs. stdlib unittest only.
"""

import math
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from fetch_road import (  # noqa: E402
    DEFAULT_NAME_DISCOUNT,
    build_graph,
    dijkstra,
    haversine,
    matches_name,
    name_discount,
    polyline_length_m,
    snap_point_to_graph,
)


def tagged_way(node_ids, name=None, highway="secondary"):
    return {
        "id": id(node_ids),
        "nodes": list(node_ids),
        "tags": {"highway": highway, "name": name or ""},
    }


class HaversineTests(unittest.TestCase):
    def test_same_point_is_zero(self):
        self.assertEqual(haversine(38.056, -122.213, 38.056, -122.213), 0.0)

    def test_equator_degree_longitude_approx_111_km(self):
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
        m = polyline_length_m([(0.0, 0.0), (0.0, 1.0)])
        self.assertGreater(m, 110_000)
        self.assertLess(m, 112_000)


class MatchesNameTests(unittest.TestCase):
    def test_case_insensitive_exact(self):
        self.assertTrue(matches_name({"name": "Carquinez Scenic Drive"},
                                     ["Carquinez Scenic Drive"]))
        self.assertTrue(matches_name({"name": "CARQUINEZ SCENIC DRIVE"},
                                     ["carquinez scenic drive"]))

    def test_no_name(self):
        self.assertFalse(matches_name({}, ["McEwen Road"]))

    def test_empty_names(self):
        self.assertFalse(matches_name({"name": "X"}, []))

    def test_other_name(self):
        self.assertFalse(matches_name({"name": "Pomona St"},
                                      ["Carquinez Scenic Drive"]))


class NameDiscountTests(unittest.TestCase):
    def test_named_way_discounted(self):
        self.assertEqual(name_discount({"name": "Carquinez Scenic Drive"},
                                       ["Carquinez Scenic Drive"]),
                         DEFAULT_NAME_DISCOUNT)

    def test_unnamed_way_full_cost(self):
        self.assertEqual(name_discount({"name": ""}, ["Carquinez Scenic Drive"]),
                         1.0)
        self.assertEqual(name_discount({}, ["Carquinez Scenic Drive"]), 1.0)

    def test_other_name_full_cost(self):
        self.assertEqual(name_discount({"name": "Pomona St"},
                                       ["Carquinez Scenic Drive"]),
                         1.0)

    def test_no_names_no_discount(self):
        self.assertEqual(name_discount({"name": "Carquinez Scenic Drive"}, []),
                         1.0)


class BuildGraphTests(unittest.TestCase):
    def setUp(self):
        self.nodes = {
            1: (0.0, 0.0),
            2: (0.0, 0.001),
            3: (0.0, 0.002),
            4: (0.0, 0.003),
        }

    def test_nodes_and_edges(self):
        # Two ways sharing node 3: 1-2-3 and 3-4.
        ways = [
            tagged_way([1, 2, 3], name="Road A"),
            tagged_way([3, 4], name="Road B"),
        ]
        adj = build_graph(self.nodes, ways, [])
        self.assertEqual(set(adj), {1, 2, 3, 4})
        # 1-2-3-4 chain.
        self.assertIn(2, dict(adj[1]))
        self.assertIn(1, dict(adj[2]))
        self.assertIn(3, dict(adj[2]))
        self.assertIn(4, dict(adj[3]))

    def test_undirected_edges(self):
        ways = [tagged_way([1, 2], name="Road A")]
        adj = build_graph(self.nodes, ways, [])
        self.assertIn(2, dict(adj[1]))
        self.assertIn(1, dict(adj[2]))

    def test_single_node_way_skipped(self):
        ways = [tagged_way([1], name="Road A")]
        adj = build_graph(self.nodes, ways, [])
        self.assertEqual(adj[1], [])

    def test_edge_weight_discount_for_named(self):
        # Two parallel 1-2 connections: one named (discounted), one not.
        nodes = {1: (0.0, 0.0), 2: (0.0, 0.001)}  # ~111 m apart
        d = haversine(0.0, 0.0, 0.0, 0.001)
        ways = [
            tagged_way([1, 2], name="Named Rd"),
            tagged_way([1, 2]),
        ]
        adj = build_graph(nodes, ways, ["Named Rd"])
        edges = [e[1] for e in adj[1] if e[0] == 2]
        self.assertEqual(len(edges), 2)
        self.assertAlmostEqual(min(edges), d * DEFAULT_NAME_DISCOUNT)
        self.assertAlmostEqual(max(edges), d)

    def test_non_drivable_way_skipped(self):
        ways = [tagged_way([1, 2], name="Trail", highway="path")]
        adj = build_graph(self.nodes, ways, [])
        self.assertEqual(adj[1], [])
        self.assertEqual(adj[2], [])

    def test_unknown_node_skipped(self):
        ways = [tagged_way([1, 99], name="Road A")]
        adj = build_graph(self.nodes, ways, [])
        self.assertEqual(adj[1], [])


class SnapPointToGraphTests(unittest.TestCase):
    def setUp(self):
        self.nodes = {
            1: (38.0, -122.0),
            2: (38.001, -122.0),   # ~111 m north of node 1
            3: (38.1, -122.0),     # far
        }
        self.adj = {1: [], 2: [], 3: []}

    def test_snaps_to_nearest_within_tolerance(self):
        # 38.0002 is ~22 m from node 1 (38.0) and ~88 m from node 2 (38.001).
        nid, d = snap_point_to_graph(38.0002, -122.0, self.nodes, self.adj,
                                     tolerance_m=200.0)
        self.assertEqual(nid, 1)
        self.assertLess(d, 200.0)

    def test_returns_none_outside_tolerance(self):
        nid, d = snap_point_to_graph(38.0005, -122.0, self.nodes, self.adj,
                                     tolerance_m=10.0)
        self.assertIsNone(nid)
        self.assertIsNone(d)

    def test_returns_none_for_empty_graph(self):
        nid, d = snap_point_to_graph(38.0, -122.0, {}, {}, tolerance_m=200.0)
        self.assertIsNone(nid)
        self.assertIsNone(d)


class DijkstraTests(unittest.TestCase):
    def test_simple_path(self):
        nodes = {1: (0.0, 0.0), 2: (0.0, 1.0), 3: (0.0, 2.0)}
        adj = {1: [(2, 1.0)], 2: [(1, 1.0), (3, 1.0)], 3: [(2, 1.0)]}
        path, cost = dijkstra(1, 3, adj)
        self.assertEqual(path, [1, 2, 3])
        self.assertEqual(cost, 2.0)

    def test_start_equals_end(self):
        nodes = {1: (0.0, 0.0)}
        adj = {1: []}
        path, cost = dijkstra(1, 1, adj)
        self.assertEqual(path, [1])
        self.assertEqual(cost, 0.0)

    def test_unreachable(self):
        nodes = {1: (0.0, 0.0), 2: (0.0, 1.0), 3: (0.0, 2.0)}
        adj = {1: [(2, 1.0)], 2: [(1, 1.0)], 3: []}
        self.assertIsNone(dijkstra(1, 3, adj))

    def test_picks_cheaper_over_direct(self):
        # Direct edge 1-3 cost 10, indirect 1-2-3 cost 1+1.
        nodes = {1: (0.0, 0.0), 2: (0.0, 1.0), 3: (0.0, 2.0)}
        adj = {1: [(2, 1.0), (3, 10.0)],
               2: [(1, 1.0), (3, 1.0)],
               3: [(1, 10.0), (2, 1.0)]}
        path, cost = dijkstra(1, 3, adj)
        self.assertEqual(path, [1, 2, 3])
        self.assertEqual(cost, 2.0)


class RoutePreferenceTests(unittest.TestCase):
    """Named road preferred over parallel/unnamed streets; decoy not chosen."""

    def _make_graph(self):
        # A--named-->B--connector-->C is the cheap preferred route.
        # B--decoy-->D--connector-->C is a long unnamed detour that also
        # connects B to C but must NOT be chosen.
        nodes = {
            1: (38.0, -122.0),   # A
            2: (38.001, -122.0), # B (~111 m north of A)
            3: (38.002, -122.0), # C
            4: (38.0005, -122.001),  # D (decoy branch)
        }
        ways = [
            tagged_way([1, 2], name="Main Street"),   # named, discounted
            tagged_way([2, 3], name="Connector"),     # named, discounted
            tagged_way([2, 4]),                       # decoy, unnamed
            tagged_way([4, 3]),                       # decoy, unnamed
        ]
        adj = build_graph(nodes, ways, ["Main Street", "Connector"])
        return nodes, adj

    def test_prefers_named_road_over_decoy(self):
        nodes, adj = self._make_graph()
        # Snap start at node 1 coord, end at node 3 coord.
        start_node, _ = snap_point_to_graph(38.0, -122.0, nodes, adj, 500.0)
        end_node, _ = snap_point_to_graph(38.002, -122.0, nodes, adj, 500.0)
        self.assertEqual(start_node, 1)
        self.assertEqual(end_node, 3)

        path, cost = dijkstra(start_node, end_node, adj)
        self.assertEqual(path, [1, 2, 3])  # named route, not decoy via 4
        self.assertNotIn(4, path)

    def test_without_names_discount_decoy_may_win(self):
        # With no name preference, cost is pure haversine; the geometry
        # here makes decoy longer, but the point is names are optional.
        nodes = {
            1: (38.0, -122.0),
            2: (38.001, -122.0),
            3: (38.002, -122.0),
            4: (38.0005, -122.001),
        }
        adj = build_graph(nodes, [
            tagged_way([1, 2], name="Main Street"),
            tagged_way([2, 3], name="Connector"),
            tagged_way([2, 4]),
            tagged_way([4, 3]),
        ], [])
        path, cost = dijkstra(1, 3, adj)
        self.assertEqual(path, [1, 2, 3])


if __name__ == "__main__":
    unittest.main()
