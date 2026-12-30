# East Bay Backroads

A touge driving game built from real map data: 3D reconstructions of favorite
back roads around the Bay Area, generated from OpenStreetMap road geometry and
real elevation data, then raced point-to-point (hill climb / downhill) or as loops.

## Vision

Pick a real road — Redwood Road, Grizzly Peak, Mines Road, Calaveras, Palomares —
and drive it in 3D with its actual corners, crests, and camber approximated from
real-world data. Arcade-leaning handling, sim-respecting roads.

## How it works (planned pipeline)

1. **Fetch** — pull a road's geometry from OpenStreetMap (Overpass API) by name/way IDs.
2. **Elevate** — sample elevation along the centerline (SRTM / USGS DEM), smooth it.
3. **Build** — generate a road ribbon mesh (width, shoulders, guardrails where tagged),
   terrain from the DEM, scatter trees/props by land-use tags.
4. **Drive** — Godot 4 vehicle physics, chase cam, checkpoints, ghost/timer for touge runs.

## Status

The playable prototype covers Carquinez Scenic Drive and McEwen Road.
Use W/S for throttle and reverse, A/D to steer.

See [design status](STATUS.md) for the single-player scope, visual direction,
handling goals and open decisions.

## Run from a fresh checkout

Run these commands in PowerShell from the repository root with Python 3
and Godot 4.5.1 on PATH. The first two commands need network access for
Overpass and elevation data. Skip them if the elevated route and DEM are cached.

```powershell
py tools/fetch_road.py --bbox "38.01,-122.22,38.06,-122.17" --start "38.05159,-122.20868" --end "38.01437,-122.17788" --names "Carquinez Scenic Drive,McEwen Road"
py tools/elevate.py
Copy-Item data/m1_elevated.geojson game/assets/
py tools/build_road.py --out game/assets/m1_road.gltf
Copy-Item game/assets/m1_road.meta.json data/
py tools/build_terrain.py --out game/assets/m1_terrain.gltf
godot --headless --path game --import
godot --path game
```

For an automated startup and input check, run
`godot --headless --path game --script ../tools/tests/drive_smoke.gd`.
If an earlier failed import persists, reimport both glTF scenes in the editor.

## Stack

- Godot 4 (game)
- Python (data pipeline: OSM + elevation → mesh data)
- OpenStreetMap data © OpenStreetMap contributors, ODbL

## Roads wishlist

- [ ] Carquinez Scenic Drive + McEwen Road (Crockett → Port Costa → Franklin Canyon) ← M1
- [ ] Redwood Road (Oakland/Castro Valley)
- [ ] Grizzly Peak Blvd (Berkeley/Oakland hills)
- [ ] Mines Road (Livermore → Mt. Hamilton)
- [ ] Calaveras Road (Milpitas/Sunol)
- [ ] Palomares Road (Castro Valley/Sunol)
- [ ] Skyline Blvd (Oakland)
- [ ] Norris Canyon / Crow Canyon (San Ramon/Castro Valley)

## M3 tire and steering preview

Run the game and press **F3** to transfer from arcade driving at your current
speed, or launch with `godot --path game -- --chassis`. At the route start
the preview uses the first long straight so all four wheels have pavement.
Allow a moment for the road and terrain collision meshes to build.

Both modes display applied input percentages. Positive steering turns left.

- **R2 / W** accelerates. Shift + W targets 45%.
- **L2 / S / Space** brakes without selecting reverse.
- **Left stick / A and D** steer with speed-sensitive limits.
- **Cross / Ctrl** operates the handbrake. Hold **Square / V** near rest to reverse.
- In F3, **T** spins the wheels, **R** resets and **F3** returns to arcade.

F3 uses provisional wheel torque and rear handbrake. Arcade approximates
the handbrake with deceleration. See [input checks](docs/m3-input.md).
