"""M2 3b independent mesh audit tests using synthetic geometry."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from check_corridor import Grid, corridor, faces  # noqa: E402


class CorridorTests(unittest.TestCase):
    def test_mesh_diagonal_not_bilinear(self):
        # NW and SE peaks, NE-SW valley. Midpoint is on valley edge.
        grid = Grid([(0, 6, 4), (2, 0, 4), (0, 0, 0), (2, 8, 0)])
        self.assertEqual(grid.height(1, 2), 0)
        self.assertEqual(grid.height(.5, 3), 3)
        self.assertEqual(grid.height(1.5, 1), 4)
        self.assertEqual(grid.height(2, 0), 8)
        with self.assertRaises(ValueError):
            grid.height(3, 0)

    def test_shoulders_caps_and_grade(self):
        road = [(0, 2, 3.5), (0, 2, -3.5), (10, 7, 3.5), (10, 7, -3.5)]
        samples = {(x, y, round(z, 10)) for x, y, z in corridor(road, 7)}
        for x in range(11):
            for z in (-4.5, 0, 4.5):
                self.assertIn((x, 2 + .5 * x, z), samples)
        self.assertIn((-4.5, 2, 0), samples)
        self.assertIn((14.5, 7, 0), samples)

    def test_face_interior_grade(self):
        samples = list(faces([(0, 1, 0), (4, 5, 0), (0, 1, 4)], [0, 1, 2]))
        self.assertTrue(any(x > 0 and z > 0 and x + z < 4 for x, y, z in samples))
        for x, y, z in samples:
            self.assertAlmostEqual(y, x + 1)
