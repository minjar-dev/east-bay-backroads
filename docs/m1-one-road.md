# M1 Spec — One road, end to end

Goal: prove the pipeline on a single road before building game systems.

## Scope
1. `tools/fetch_road.py` — given a road name + bounding box, query Overpass for
   drivable ways, stitch into one ordered centerline, save GeoJSON to `data/`.
   Print: point count, total length (km), bounding box.
2. `tools/elevate.py` — sample elevation for each centerline point (SRTM tiles or
   an elevation API), smooth with a moving average, save enriched GeoJSON.
   Print: min/max elevation, total climb.
3. `tools/build_road.py` — centerline → ribbon mesh data (vertices/indices/UVs)
   in local meters, constant width (7 m), saved as JSON/binary Godot can load.
   Print: vertex/triangle counts, length check vs step 1 (must match within 2%).
4. Godot scene: load ribbon mesh, flat ground plane, placeholder car
   (VehicleBody3D or simple kinematic), chase camera, drive the road.

## Definition of done
- All three scripts run back-to-back on Redwood Road from a clean checkout.
- Length/elevation sanity numbers printed and plausible vs. the real road.
- Screenshot/video of driving the generated road in Godot.
- Unit tests for projection + ribbon generation pass.

## Out of scope for M1
Terrain mesh, trees/props, guardrails, timing/ghosts, menus, other roads, polish.
