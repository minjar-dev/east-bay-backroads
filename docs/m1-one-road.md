# M1 Spec — One road, end to end

Goal: prove the pipeline on a single road before building game systems.

## Scope
0. `tools/smooth_road.py` — fit a centripetal Catmull-Rom spline through the
   fetched centerline, clamp the endpoints so the real route start/end are
   preserved exactly, adaptively resample with denser stations in curves and
   uniform spacing on straights (~5 m base), smooth the elevation profile, and
   save a smoothed GeoJSON in place. Print: point count, original vs smoothed
   length (must stay within 2%), elevation range.
1. `tools/fetch_road.py` — given road names + bounding box, query Overpass for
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

Smoothing preserves the real route endpoints and total length within ±2% and
feeds the same downstream artifacts (ribbon, gravel apron, contact collider)
without changing any handling or tire parameters.

## Definition of done
- All three scripts run back-to-back on the M1 segment from a clean checkout.
- Length/elevation sanity numbers printed and plausible vs. the real road.
- Screenshot/video of driving the generated road in Godot.
- Unit tests for projection + ribbon generation pass.

## Out of scope for M1
Terrain mesh, trees/props, guardrails, timing/ghosts, menus, other roads, polish.

## M1 segment (chosen by James, Dec 28, 2026)
**Carquinez Scenic Drive + McEwen Road**: Crockett (Pomona St, east edge of town)
→ Port Costa → McEwen Road south to Franklin Canyon Road junction.
Expected length ~4.5 mi / ~7.3 km total (~2.1 mi Scenic Drive + ~2.4 mi McEwen);
sanity-check fetched length against that, investigate if off by >10%.

Fetch pitfalls specific to this segment:
- East of Port Costa, Carquinez Scenic Drive becomes the George Miller Trail
  (closed to cars since 1983 landslides) — exclude trail/path ways; the drivable
  road ends at the Port Costa gate. Do not stitch through to Martinez.
  Confirmed: OSM maps George Miller Trail east of Port Costa as
  `highway=path` / `highway=track`, which the drivable-highway filter drops.
  The drivable Carquinez Scenic Drive + McEwen Road centerline is continuous
  at their Port Costa junction node (38.04115, -122.19220).
- Two road names, one route: stitch Carquinez Scenic Drive + McEwen Road at
  their junction near Port Costa; verify the join point, don't assume it.
  Confirmed: the named ways share an exact OSM node at Port Costa, so graph
  routing bridges them without fabricating geometry.
- Pomona Street through Crockett is urban — start the segment where Pomona
  becomes Carquinez Scenic Drive at the east edge of town.
