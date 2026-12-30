"""A crest between samples must clear even when all grid corners miss the road."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_terrain import clear_faces


class ClearanceTests(unittest.TestCase):
    def test_interior_diagonal(self):
        grid = [(0, 0, 10), (10, 10, 10), (0, 10, 0), (10, 0, 0)]
        # The high diagonal crosses the interior of a flat triangular ribbon.
        clear_faces(grid, 2, [[(2, 6, 6), (8, 6, 6), (5, 6, 2)]], 0.05)
        self.assertLessEqual((grid[1][1] + grid[2][1]) / 2, 5.95)

    def test_already_clear(self):
        grid = [(0, 0, 10), (10, 0, 10), (0, 0, 0), (10, 0, 0)]
        original = grid.copy()
        clear_faces(grid, 2, [[(2, 6, 6), (8, 6, 6), (5, 6, 2)]], 0.05)
        self.assertEqual(grid, original)
