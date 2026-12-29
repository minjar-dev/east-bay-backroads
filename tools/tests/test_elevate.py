"""Unit tests for tools/elevate.py (M1 step 2).

Written from docs/m1-one-road.md and the step 2 plan before the implementation.
No network: all fixtures are synthetic. stdlib unittest only.
"""

import math
import struct
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from elevate import (  # noqa: E402
    VOID,
    bilinear_sample,
    dem_tile_id,
    dem_tile_ids_for_bbox,
    moving_average,
    read_hgt,
    total_climb,
)


class VoidTests(unittest.TestCase):
    def test_void_sentinel(self):
        self.assertEqual(VOID, -32768)


class DemTileIdTests(unittest.TestCase):
    def test_northern_western(self):
        # San Francisco area: lat 37.x, lon -122.x -> tile N37W123
        # (skadi names tiles by SW corner; lon -122.4 floors to -123)
        self.assertEqual(dem_tile_id(37.7749, -122.4194), "N37W123")
    def test_southern_eastern(self):
        self.assertEqual(dem_tile_id(-33.8688, 151.2093), "S34E151")
    def test_equator_prime_meridian(self):
        self.assertEqual(dem_tile_id(0.0, 0.0), "N00E000")
        # -0.0 floors to -0 which is >= 0, so it's N/E, not S/W
        self.assertEqual(dem_tile_id(-0.0, -0.0), "N00E000")
    def test_lat_floor(self):
        # 37.9 -> N37 (floor), -122.0 -> W122
        self.assertEqual(dem_tile_id(37.99, -122.0), "N37W122")


class DemTileIdsForBboxTests(unittest.TestCase):
    def test_single_tile(self):
        # bbox within one degree of lat, but lon -122.2 floors to -123
        tiles = dem_tile_ids_for_bbox(37.9, -122.2, 38.0, -122.1)
        self.assertEqual(tiles, {"N37W123", "N38W123"})
    def test_multi_tile(self):
        tiles = dem_tile_ids_for_bbox(37.9, -122.2, 38.1, -122.0)
        self.assertEqual(tiles, {"N37W123", "N38W123", "N37W122", "N38W122"})
    def test_negative_lon_spans_two_tiles(self):
        tiles = dem_tile_ids_for_bbox(37.9, -122.1, 38.0, -121.9)
        self.assertEqual(tiles, {"N37W123", "N38W123", "N37W122", "N38W122"})


class HgtTests(unittest.TestCase):
    def test_read_hgt_roundtrip(self):
        tmp = Path(__file__).with_suffix(".test.hgt")
        try:
            # 3x3 grid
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


class BilinearSampleTests(unittest.TestCase):
    def test_exact_on_plane(self):
        # z = 100 + 10*row + 5*col ; sample at cell centers should be exact.
        grid = [
            [100, 105, 110],
            [110, 115, 120],
            [120, 125, 130],
        ]
        # (row=0.5, col=0.5) -> center of cell (0,0): average of 4 corners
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
        # Only non-void cell is (1,1)=50; nearest fallback should give 50.
        v = bilinear_sample(grid, 0.5, 0.5)
        self.assertEqual(v, 50)
    def test_all_void_returns_none(self):
        grid = [[VOID, VOID], [VOID, VOID]]
        self.assertIsNone(bilinear_sample(grid, 0.5, 0.5))


class MovingAverageTests(unittest.TestCase):
    def test_constant_unchanged(self):
        data = [10.0, 10.0, 10.0, 10.0, 10.0]
        self.assertEqual(moving_average(data, 5), data)
    def test_edges_shorter_window(self):
        # Window 5: index 0 averages indices 0..2, last averages last 3.
        data = [1.0, 2.0, 3.0, 4.0, 5.0]
        out = moving_average(data, 5)
        self.assertAlmostEqual(out[0], (1 + 2 + 3) / 3)
        self.assertAlmostEqual(out[-1], (3 + 4 + 5) / 3)
    def test_spike_reduced(self):
        data = [10.0, 10.0, 100.0, 10.0, 10.0]
        out = moving_average(data, 5)
        self.assertLess(out[2], 100.0)
        self.assertGreater(out[2], 10.0)
    def test_nulls_skipped(self):
        data = [10.0, None, 10.0, None, 10.0]
        out = moving_average(data, 5)
        self.assertAlmostEqual(out[2], 10.0)
    def test_all_null_returns_null(self):
        self.assertEqual(moving_average([None, None, None], 3), [None, None, None])


class TotalClimbTests(unittest.TestCase):
    def test_monotonic_up(self):
        self.assertEqual(total_climb([0.0, 10.0, 20.0, 30.0]), 30.0)
    def test_flat(self):
        self.assertEqual(total_climb([5.0, 5.0, 5.0]), 0.0)
    def test_down_only(self):
        self.assertEqual(total_climb([30.0, 20.0, 10.0]), 0.0)
    def test_mixed(self):
        # 0 -> 10 (climb 10) -> 5 (no) -> 20 (climb 15) -> 20 (no) -> 15 (no)
        self.assertEqual(total_climb([0.0, 10.0, 5.0, 20.0, 20.0, 15.0]), 25.0)
    def test_nulls_skipped(self):
        self.assertEqual(total_climb([0.0, None, 10.0, None, 20.0]), 20.0)


class CliTests(unittest.TestCase):
    def test_help_exits_zero(self):
        import subprocess
        result = subprocess.run(
            [sys.executable, str(Path(__file__).resolve().parent.parent / "elevate.py"), "--help"],
            capture_output=True, text=True,
        )
        self.assertEqual(result.returncode, 0)
        self.assertIn("--in", result.stdout)


if __name__ == "__main__":
    unittest.main()
