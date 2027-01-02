"""Unit tests for tools/smooth_road.py (M1 centerline smoothing).

Written from the road/smooth-join plan before the implementation:
Catmull-Rom spline through the centerline, adaptive resampling with denser
stations in curves, smoothed elevation profile, endpoints and real-route
length preserved within tolerance.

No network: all fixtures are synthetic. stdlib unittest only.
"""

import math
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from smooth_road import (  # noqa: E402
    CATMULL_ROM_ALPHA,
    DEFAULT_ELEV_WINDOW_M,
    DEFAULT_SPACING_M,
    EARTH_RADIUS_M,
    LENGTH_TOLERANCE,
    MAX_VERTICAL_CURVATURE,
    arc_length_samples,
    station_arc_lengths,
    catmull_rom,
    centerline_length_m,
    chord_length_parameters,
    curvature,
    haversine,
    polyline_length_m,
    smooth_centerline,
    smooth_elevations,
)


def make_straight(n=6, spacing=10.0):
    """Straight line along +X, `spacing` m apart, flat elevation."""
    return [(i * spacing, 0.0, 0.0) for i in range(n)]


def make_curve():
    """Quarter circle of radius 100 m in XZ, flat elevation."""
    return [
        (100.0 * math.cos(a), 0.0, 100.0 * math.sin(a))
        for a in [i * math.pi / 16 for i in range(9)]
    ]


class HaversineTests(unittest.TestCase):
    def test_same_point_is_zero(self):
        self.assertEqual(haversine(38.056, -122.213, 38.056, -122.213), 0.0)

    def test_positive(self):
        self.assertGreater(haversine(0, 0, 1, 0), 0)


class CenterlineLengthTests(unittest.TestCase):
    def test_empty_single(self):
        self.assertEqual(centerline_length_m([]), 0.0)
        self.assertEqual(centerline_length_m([(0.0, 0.0, 0.0)]), 0.0)

    def test_straight_length(self):
        pts = make_straight(6, 10.0)
        self.assertAlmostEqual(centerline_length_m(pts), 50.0)

    def test_quarter_circle_length(self):
        pts = make_curve()
        approx = centerline_length_m(pts)
        self.assertAlmostEqual(approx, 100.0 * math.pi / 2, delta=1.0)


class CatmullRomTests(unittest.TestCase):
    def test_interpolates_control_points(self):
        pts = make_straight(5, 10.0)
        t = chord_length_parameters(pts)
        for i, p in enumerate(pts):
            q = catmull_rom(pts, t, t[i])
            self.assertAlmostEqual(q[0], p[0], delta=1e-6)
            self.assertAlmostEqual(q[1], p[1], delta=1e-6)
            self.assertAlmostEqual(q[2], p[2], delta=1e-6)

    def test_endpoints_exact(self):
        pts = make_curve()
        t = chord_length_parameters(pts)
        first = catmull_rom(pts, t, t[0])
        last = catmull_rom(pts, t, t[-1])
        self.assertAlmostEqual(first[0], pts[0][0], delta=1e-6)
        self.assertAlmostEqual(first[2], pts[0][2], delta=1e-6)
        self.assertAlmostEqual(last[0], pts[-1][0], delta=1e-6)
        self.assertAlmostEqual(last[2], pts[-1][2], delta=1e-6)

    def test_midpoint_stays_on_straight_line(self):
        pts = make_straight(5, 10.0)
        t = chord_length_parameters(pts)
        q = catmull_rom(pts, t, 25.0)  # between t=20 and t=30
        self.assertAlmostEqual(q[1], 0.0, delta=1e-6)
        self.assertAlmostEqual(q[2], 0.0, delta=1e-6)


class ChordParameterTests(unittest.TestCase):
    def test_monotonic_and_start_zero(self):
        pts = make_curve()
        t = chord_length_parameters(pts)
        self.assertEqual(t[0], 0.0)
        self.assertTrue(all(b >= a for a, b in zip(t, t[1:])))


class CurvatureTests(unittest.TestCase):
    def test_straight_has_zero_curvature(self):
        pts = make_straight(7, 10.0)
        t = chord_length_parameters(pts)
        for i in range(1, len(pts) - 1):
            self.assertAlmostEqual(curvature(pts, t, t[i]), 0.0, delta=1e-6)

    def test_curve_has_positive_curvature(self):
        pts = make_curve()
        t = chord_length_parameters(pts)
        k = curvature(pts, t, t[len(t) // 2])
        self.assertGreater(k, 1e-4)


class ArcLengthTests(unittest.TestCase):
    def test_matches_polyline_length(self):
        pts = make_curve()
        t = chord_length_parameters(pts)
        samples = arc_length_samples(pts, t, 64)
        self.assertAlmostEqual(samples[-1][1], centerline_length_m(pts), delta=0.5)


class SmoothCenterlineTests(unittest.TestCase):
    def test_endpoints_preserved(self):
        pts = make_curve()
        out, _ = smooth_centerline(pts)
        self.assertAlmostEqual(out[0][0], pts[0][0], delta=1e-6)
        self.assertAlmostEqual(out[0][2], pts[0][2], delta=1e-6)
        self.assertAlmostEqual(out[-1][0], pts[-1][0], delta=1e-6)
        self.assertAlmostEqual(out[-1][2], pts[-1][2], delta=1e-6)

    def test_endpoint_elevations_preserved(self):
        pts = [(0.0, 0.0, 0.0), (50.0, 10.0, 0.0), (100.0, 0.0, 0.0)]
        out, elevs = smooth_centerline(pts)
        self.assertAlmostEqual(elevs[0], 0.0)
        self.assertAlmostEqual(elevs[-1], 0.0)

    def test_length_within_tolerance(self):
        pts = make_curve()
        out, _ = smooth_centerline(pts)
        original = centerline_length_m(pts)
        smoothed = centerline_length_m(out)
        rel = abs(smoothed - original) / original
        self.assertLessEqual(rel, LENGTH_TOLERANCE)

    def test_curve_gets_denser_stations(self):
        straight = make_straight(12, 10.0)  # 110 m long
        curve = make_curve()  # ~157 m quarter circle
        straight_out, _ = smooth_centerline(straight)
        curve_out, _ = smooth_centerline(curve)
        straight_density = len(straight_out) / centerline_length_m(straight_out)
        curve_density = len(curve_out) / centerline_length_m(curve_out)
        self.assertGreater(curve_density, straight_density)

    def test_too_few_points_returned_unchanged(self):
        pts = make_straight(2, 10.0)
        out, elevs = smooth_centerline(pts)
        self.assertEqual(out, pts)
        self.assertEqual(elevs, [0.0, 0.0])


def elev_lengths(elevs: list[float], spacing: float = 10.0) -> list[float]:
    """Cumulative arc length for a straight, evenly spaced profile."""
    return [i * spacing for i in range(len(elevs))]


class SmoothElevationsTests(unittest.TestCase):
    def test_endpoints_exact(self):
        elevs = [0.0, 10.0, 50.0, 10.0, 0.0]
        lengths = elev_lengths(elevs)
        out = smooth_elevations(elevs, lengths, 20.0)
        self.assertAlmostEqual(out[0], elevs[0])
        self.assertAlmostEqual(out[-1], elevs[-1])

    def test_spike_reduced(self):
        elevs = [10.0, 10.0, 100.0, 10.0, 10.0]
        lengths = elev_lengths(elevs)
        out = smooth_elevations(elevs, lengths, 20.0)
        self.assertLess(out[2], 100.0)
        self.assertGreater(out[2], 10.0)

    def test_constant_unchanged(self):
        elevs = [7.0, 7.0, 7.0, 7.0]
        lengths = elev_lengths(elevs)
        self.assertEqual(smooth_elevations(elevs, lengths, 20.0), elevs)

    def test_window_scoped_by_distance_not_count(self):
        # With a 30 m window, a spike 40 m away must not influence a station,
        # regardless of how many stations lie between them (every 10 m here).
        elevs = [0.0, 0.0, 100.0, 0.0, 0.0, 0.0, 0.0]
        lengths = elev_lengths(elevs, 10.0)
        out = smooth_elevations(elevs, lengths, 30.0)
        self.assertAlmostEqual(out[4], 0.0)  # x=40 m: spike at x=20 m is outside
        self.assertAlmostEqual(out[2], 100.0 / 3.0)  # x=20 m: x=10,20,30 m


class DefaultsTests(unittest.TestCase):
    def test_defaults(self):
        self.assertEqual(DEFAULT_SPACING_M, 5.0)
        self.assertEqual(DEFAULT_ELEV_WINDOW_M, 100.0)
        self.assertEqual(LENGTH_TOLERANCE, 0.02)
        self.assertAlmostEqual(CATMULL_ROM_ALPHA, 0.5)
        self.assertAlmostEqual(MAX_VERTICAL_CURVATURE, 0.002)


class CliTests(unittest.TestCase):
    def test_help_exits_zero(self):
        import subprocess
        result = subprocess.run(
            [sys.executable, str(Path(__file__).resolve().parent.parent / "smooth_road.py"), "--help"],
            capture_output=True, text=True,
        )
        self.assertEqual(result.returncode, 0)
        self.assertIn("--in", result.stdout)


if __name__ == "__main__":
    unittest.main()
