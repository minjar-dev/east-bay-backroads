"""Audit the exported road ribbon and both shoulders against terrain faces.

Uses the build_terrain.py regular grid topology (NE to SW diagonals).
Road source © OpenStreetMap contributors.
"""
import argparse
from bisect import bisect_right
from collections.abc import Iterable, Iterator
import json
import math
from pathlib import Path
import struct

Point = tuple[float, float, float]


class Grid:
    def __init__(self, vertices: list[Point]) -> None:
        self.vertices = vertices
        cols = next(i for i, p in enumerate(vertices) if p[2] != vertices[0][2])
        self.east = [p[0] for p in vertices[:cols]]
        self.south = [-p[2] for p in vertices[::cols]]

    def height(self, x: float, z: float) -> float:
        if not (self.east[0] <= x <= self.east[-1] and self.south[0] <= -z <= self.south[-1]):
            raise ValueError(f"sample outside terrain at {x}, {z}")
        n = len(self.east)
        c = min(n - 2, bisect_right(self.east, x) - 1)
        r = min(len(self.south) - 2, bisect_right(self.south, -z) - 1)
        u = (x - self.east[c]) / (self.east[c + 1] - self.east[c])
        v = (-z - self.south[r]) / (self.south[r + 1] - self.south[r])
        i = r * n + c
        p = self.vertices
        ne, sw = p[i + 1][1], p[i + n][1]
        if u + v <= 1:
            return p[i][1] * (1 - u - v) + ne * u + sw * v
        return p[i + n + 1][1] * (u + v - 1) + ne * (1 - v) + sw * (1 - u)


def corridor(road: list[Point], width: float) -> Iterator[Point]:
    """Check segment strips, both edge limits and round caps at every joint."""
    radius = width / 2 + 1
    centers = [((a[0]+b[0])/2, a[1], (a[2]+b[2])/2)
               for a, b in zip(road[::2], road[1::2])]
    rings = math.ceil(radius)
    for x, y, z in centers:
        for k in range(1, rings + 1):
            d = radius * k / rings
            count = 4 * math.ceil(math.pi * d / 2)
            for j in range(count):
                angle = math.tau * j / count
                yield x + d * math.cos(angle), y, z + d * math.sin(angle)
    for (x, y, z), (bx, by, bz) in zip(centers, centers[1:]):
        dx, dz = bx - x, bz - z
        length = math.hypot(dx, dz)
        if not length:
            continue
        steps = math.ceil(length)
        for i in range(steps + 1):
            t = i / steps
            for k in range(-rings, rings + 1):
                d = radius * k / rings
                yield (x + t*dx - d*dz/length, y + t*(by-y), z + t*dz + d*dx/length)


def faces(road: list[Point], indices: list[int]) -> Iterator[Point]:
    """Barycentric grid with spacing bounded by the longest face edge."""
    for start in range(0, len(indices), 3):
        a, b, c = (road[i] for i in indices[start:start + 3])
        n = max(1, math.ceil(max(math.dist(a,b), math.dist(b,c), math.dist(c,a))))
        for i in range(n + 1):
            for j in range(n - i + 1):
                yield tuple(((n-i-j)*u + i*v + j*w)/n for u,v,w in zip(a,b,c))


def read_mesh(path: Path) -> tuple[list[Point], memoryview, dict]:
    """Read tightly packed, single-buffer glTF from the project exporters."""
    doc = json.loads(path.read_text(encoding="utf-8"))
    blob = memoryview((path.parent / doc["buffers"][0]["uri"]).read_bytes())
    prim = doc["meshes"][0]["primitives"][0]

    def view(accessor: dict) -> memoryview:
        buf = doc["bufferViews"][accessor["bufferView"]]
        start = buf["byteOffset"]
        return blob[start:start + buf["byteLength"]]

    pos = doc["accessors"][prim["attributes"]["POSITION"]]
    idx = doc["accessors"][prim["indices"]]
    return list(struct.iter_unpack("<fff", view(pos))), view(idx), idx


def audit(name: str, grid: Grid, samples: Iterable[Point]) -> float:
    worst = -math.inf
    for count, (x, y, z) in enumerate(samples, 1):
        delta = grid.height(x, z) - y
        if not math.isfinite(delta):
            raise ValueError("non-finite sample")
        if delta > worst:
            worst, location = delta, (x, y, z)
    print(f"{name}: {count} samples <=1 m, max terrain-road {worst:+.6f} m "
          f"at road XYZ {tuple(round(v, 3) for v in location)}")
    return worst


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--road", type=Path, default=Path("data/m1_road.gltf"))
    parser.add_argument("--terrain", type=Path, default=Path("data/m1_terrain.gltf"))
    args = parser.parse_args()
    road, raw, idx = read_mesh(args.road)
    fmt = {5123: "<H", 5125: "<I"}[idx["componentType"]]
    indices = [i for i, in struct.iter_unpack(fmt, raw)]
    width = json.loads(args.road.with_suffix(".meta.json").read_text())["width_m"]
    grid = Grid(read_mesh(args.terrain)[0])
    strip = audit(f"{width} m + 1 m each side", grid, corridor(road, width))
    ribbon = audit("ribbon faces", grid, faces(road, indices))
    return int(max(strip, ribbon) > -0.05)


if __name__ == "__main__":
    raise SystemExit(main())
