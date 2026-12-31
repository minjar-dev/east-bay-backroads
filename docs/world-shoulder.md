# Roadside gravel and dry grass

Add a 1.25 m gravel apron on each side of the 7 m asphalt ribbon along
Carquinez Scenic Drive and McEwen Road. Start at the asphalt edge, follow the
carved terrain across the apron, and break up the outer fade with fixed gravel
color variation. Keep the center and edge markings clear. Fade the gravel at
both route ends. The apron is visual and adds no driving surface or collision.

California Gold uses sun-warmed tan gravel. Last Light uses dusty warm gravel
tinted by the dusk lighting. Both use the existing cel lighting. The
[vegetation sheet](art/concepts/carquinez/vegetation-sheet-01.jpg) guides the
amber and straw blade tips with darker roots. The
[props sheet](art/concepts/carquinez/props-sheet-01.jpg) guides the roadside
contrast. The larger roadside tufts and the wind-driven tufts both use warm
blade tips. Their placement and distance fades follow the existing scatter.

## Acceptance

- On the real route, verify the first, middle and last sections on both sides
  against the asphalt edge and the 1.25 m outer width. Verify that the mesh is
  visual-only and the live F4 toggle updates its material and the grass.
- Capture matched 1280×720 chassis chase views at Carquinez 45, the Port Costa
  approach and McEwen 350 in California Gold and Last Light.
- Measure fixed chase P95 at each location and palette with VSync disabled,
  45 warmup frames and 600 measured frames. Budget is 16.67 ms.
- Run the Python suite and the branch’s headless Godot game tests.

## Capture and performance

The 1280×720 Compatibility capture ran on the NVIDIA T500 with VSync off
and 0% GPU use at preflight. Each fixed chase view used 45 warmup frames
and 600 measured frames. Point 329 is just past the Port Costa junction
and gives a clear view up both shoulders. The budget is for these fixed
views.

| Location | Palette | Median | P95 | Screenshot |
| --- | --- | ---: | ---: | --- |
| Carquinez 45 | California Gold | 5.54 ms | 8.63 ms | [Gold](art/shots/carquinez/shoulder-carquinez-gold.jpg) |
| Carquinez 45 | Last Light | 5.59 ms | 6.75 ms | [Last Light](art/shots/carquinez/shoulder-carquinez-last-light.jpg) |
| Port Costa 329 | California Gold | 4.22 ms | 6.57 ms | [Gold](art/shots/carquinez/shoulder-port-costa-gold.jpg) |
| Port Costa 329 | Last Light | 4.08 ms | 6.96 ms | [Last Light](art/shots/carquinez/shoulder-port-costa-last-light.jpg) |
| McEwen 350 | California Gold | 5.22 ms | 7.21 ms | [Gold](art/shots/carquinez/shoulder-mcewen-gold.jpg) |
| McEwen 350 | Last Light | 5.26 ms | 7.78 ms | [Last Light](art/shots/carquinez/shoulder-mcewen-last-light.jpg) |

Reproduce the captures after importing the M1 assets.

```powershell
godot --path game --disable-vsync --resolution 1280x720 --script tests/capture_shoulder.gd
godot --headless --path game --script tests/test_gravel_shoulder.gd
```

The offline build used all 462 route points from the cached
centerline (© OpenStreetMap contributors). The asphalt centerline is 7.322 km
in plan and 7.342 km with elevation. The terrain build produced 353,082
vertices and 703,752 triangles with elevations from −38.0 m to 273.9 m.
Godot built the two 1.25 m aprons with 51,230 vertices and 81,952 triangles
in one visual mesh. The headless shoulder test verified all 924 asphalt-edge
vertices, widths on both sides, and the F4 round trip for both grass materials
and the gravel.

All 122 Python tests passed with the real-road fixture enabled. All 23
headless Godot runs passed. The arcade replay completed all 462 points at
tick 52,228 with 2.236 m peak lateral error and 0.008 mm peak wheel contact
error.

## Shoulder v2 — worn gravel apron with physics (branch world/shoulder-2)

The v2 apron keeps the 1.25 m geometry on each side of the asphalt but changes
how it reads and behaves:

- **Visual**: the inner edge at the asphalt is softly blended in, the outer
  blend is widened and broken up with world-position noise so the edge reads as
  worn gravel rather than a straight stripe. Both California Gold and Last
  Light palettes are supported via the existing F4 toggle.
- **Physics**: the apron classifies as the `gravel` surface type
  (`chassis.gd` `surface_at()`, band extended to `half_width + 1.25`). Gravel
  grip is 0.83x asphalt. Extra rolling resistance is 0.115 on gravel and
  0.130 on grass, so one wheel on gravel produces measurable pull and drag.
- **Feedback**: gravel contact raises light dust puffs (`drift_fx.gd`, no
  tread marks) and a crunch audio layer (`traction_audio.gd` driven by
  `traction_feedback.gd` `crunch`).

### Acceptance

- `surface_at` returns "gravel" at 0.25/0.65/1.0/1.25 m beyond the asphalt edge
  and "grass" at 1.5 m (see `game/tests/test_gravel_apron.gd`).
- Asphalt, gravel and grass have strictly descending tire capacity and
  steady lateral force at 8° of slip. Peak yaw in the 60 mph ABS stop with
  both right wheels on gravel stays below 15° (see `game/tests/test_tire.gd`
  and `game/tests/test_offroad.gd`).
- One wheel on gravel yaws at least 2 deg and loses more speed than the
  all-asphalt baseline (see `game/tests/test_gravel_pull.gd`).
- Gravel emits dust puffs without tread marks, and gravel contact raises
  crunch feedback (see `game/tests/test_drift_fx.gd` and
  `game/tests/test_traction_feedback.gd`).
- Capture matched 1280×720 chassis chase views at Carquinez 45, the Port Costa
  approach and McEwen 350 in California Gold and Last Light; fixed chase P95
  under the 16.67 ms budget with VSync off, 45 warmup frames and 600 measured
  frames. Fill the table below after running `capture_shoulder.gd`.

| Location | Palette | Median | P95 | Screenshot |
| --- | --- | ---: | ---: | --- |
| Carquinez 45 | California Gold | 5.54 ms | 6.74 ms | [Screenshot](art/shots/carquinez/shoulder-v2-carquinez-gold.jpg) |
| Carquinez 45 | Last Light | 5.53 ms | 6.71 ms | [Screenshot](art/shots/carquinez/shoulder-v2-carquinez-last-light.jpg) |
| Port Costa 329 | California Gold | 3.86 ms | 4.97 ms | [Screenshot](art/shots/carquinez/shoulder-v2-port-costa-gold.jpg) |
| Port Costa 329 | Last Light | 3.64 ms | 4.80 ms | [Screenshot](art/shots/carquinez/shoulder-v2-port-costa-last-light.jpg) |
| McEwen 350 | California Gold | 5.17 ms | 6.00 ms | [Screenshot](art/shots/carquinez/shoulder-v2-mcewen-gold.jpg) |
| McEwen 350 | Last Light | 4.89 ms | 5.93 ms | [Screenshot](art/shots/carquinez/shoulder-v2-mcewen-last-light.jpg) |

Reproduce the captures after importing the M1 assets.

```powershell
godot --path game --disable-vsync --resolution 1280x720 --script tests/capture_shoulder.gd
godot --headless --path game --script tests/test_gravel_shoulder.gd
godot --headless --path game --script tests/test_tire.gd
godot --headless --path game --script tests/test_gravel_apron.gd
godot --headless --path game --fixed-fps 120 --script tests/test_gravel_pull.gd
godot --headless --path game --fixed-fps 120 --script tests/test_offroad.gd
godot --headless --path game --script tests/test_drift_fx.gd
godot --headless --path game --script tests/test_traction_feedback.gd
```

### Verification (2026-12-31)

Godot 4.5.1, Compatibility renderer, NVIDIA T500. Worst P95 was 6.74 ms
against the 16.67 ms budget. The 7.342 km shoulder mesh has 51,230
vertices and 81,952 triangles.

The 0.83 gravel grip retune reduced right-pair braking yaw from 24.21°
to 10.66°. At 8° of slip, all-gravel lateral force is 11,783 N between
asphalt at 14,197 N and grass at 10,647 N.

| Surface | Stop (m) | Peak yaw (°) | Lateral force (N) | Coast speed (m/s) |
| --- | ---: | ---: | ---: | ---: |
| Asphalt | 34.77 | 0.00 | 14,197 | 25.417 |
| Front right gravel | 37.24 | 6.40 | 13,516 | 24.826 |
| Right pair gravel | 38.55 | 10.66 | 12,990 | 24.440 |
| All gravel | 41.32 | 0.00 | 11,783 | 23.332 |
| All grass | 45.44 | 0.00 | 10,647 | 23.061 |

In the two-second coast check, one rear wheel on gravel peaked at 2.13°
of yaw and lost 1.405 m/s. On asphalt, yaw was 0.00° and speed loss was
0.976 m/s. With both rear wheels on gravel, yaw was 0.00° and speed loss
was 1.844 m/s.

## Shoulder v3 — continuous wheel contact across the edge (branch world/shoulder-3)

The v3 apron keeps the 1.25 m geometry on each side of the asphalt but fixes
the sharp transition where the apron mesh floated above the contact surface:

- **Terrain**: `tools/build_terrain.py` now carves the apron band (road
  half-width + apron width = 4.75 m) to road height exactly (new
  `--apron-offset-m 0.0`, new `--apron-m 1.25`). The −0.05 m shelf and cosine
  blend to natural terrain resume outside the band, out to the 30 m corridor.
- **Mesh**: `game/scripts/gravel_shoulder.gd` widens the height blend across
  the full apron width (`smoothstep(0, 1, across)`) and feathers the clearance
  to zero at the outer edge, so the apron sits at terrain height there.
- **Edge scatter**: `game/scripts/roadside.gd` places sparse gravel rocks
  (`roadside_mesh.gd` "Gravel" part) along the feathered outer edge, with
  density tapering to zero at both route ends. Grass tufts at the edge come
  from the existing `grass.gd` corridor scatter. The apron remains visual-only
  and adds no collision.
- **Continuity**: the target is continuous wheel contact height from asphalt
  across the apron. The collision test still exceeds the step limit below.

### Acceptance

- Terrain height within the apron band matches road height within ~0.02 m at
  first/middle/last route stations (real-data test in
  `tools/tests/test_build_terrain.py`, `ApronCarvingTests`).
- Wheel contact height step across the apron band ≤ 0.02 m at first/middle/last
  stations (see `game/tests/test_wheel_height.gd`).
- Apron still adds no collision; F4 still updates both gravel and grass
  materials (`test_gravel_shoulder.gd`).
- Check that gravel rocks show along the feathered outer edge and taper
  toward both route ends.
- Capture matched 1280×720 chassis chase views at Carquinez 45, the Port Costa
  approach and McEwen 350 in California Gold and Last Light; fixed chase P95
  under the 16.67 ms budget with VSync off, 45 warmup frames and 600 measured
  frames.

| Location | Palette | Median | P95 | Screenshot |
| --- | --- | ---: | ---: | --- |
| Carquinez 45 | California Gold | 5.54 ms | 6.78 ms | [Screenshot](art/shots/carquinez/shoulder-v3-carquinez-gold.jpg) |
| Carquinez 45 | Last Light | 5.54 ms | 6.85 ms | [Screenshot](art/shots/carquinez/shoulder-v3-carquinez-last-light.jpg) |
| Port Costa 329 | California Gold | 3.60 ms | 4.83 ms | [Screenshot](art/shots/carquinez/shoulder-v3-port-costa-gold.jpg) |
| Port Costa 329 | Last Light | 3.65 ms | 4.85 ms | [Screenshot](art/shots/carquinez/shoulder-v3-port-costa-last-light.jpg) |
| McEwen 350 | California Gold | 5.13 ms | 6.02 ms | [Screenshot](art/shots/carquinez/shoulder-v3-mcewen-gold.jpg) |
| McEwen 350 | Last Light | 4.77 ms | 5.89 ms | [Screenshot](art/shots/carquinez/shoulder-v3-mcewen-last-light.jpg) |

Reproduce the captures after importing the M1 assets.

```powershell
godot --path game --disable-vsync --resolution 1280x720 --script tests/capture_shoulder.gd
godot --headless --path game --script tests/test_gravel_shoulder.gd
godot --headless --path game --script tests/test_wheel_height.gd
godot --headless --path game --script tests/test_tire.gd
godot --headless --path game --script tests/test_gravel_apron.gd
godot --headless --path game --fixed-fps 120 --script tests/test_gravel_pull.gd
godot --headless --path game --fixed-fps 120 --script tests/test_offroad.gd
```

### Verification (2026-12-31)

Merged main at `e4558ad` before testing. Python passed all 126 tests,
including the real-route apron carving checks. Godot 4.5.1 passed 24 of
26 headless scripts. `test_offroad` passed. Asphalt, front-right gravel,
right-pair gravel, all-gravel and all-grass stops measured 34.77, 37.24,
38.55, 41.32 and 45.44 m, respectively. Right-pair gravel peak braking
yaw was 10.66° (limit 15°).

`test_wheel_height` measured steps of 0.1461 m at station 231 and
0.1949 m at station 461, both at the 3.50 m asphalt edge. The worst
step exceeds the 0.02 m limit, so wheel-contact continuity fails
acceptance. `test_burnout` also failed its output-count assertion with
0 front and 6 rear smoke emissions. The same failure and counts
reproduced on main at `e4558ad`.

The terrain rebuilt from the cached SRTM tile with a 1.25 m apron and
zero apron offset. It had 353,082 vertices and 703,752 triangles, with
elevations from −38.0 m to 273.9 m. The 7.342 km shoulder had 51,230
vertices and 81,952 triangles, and the scene placed 2,812 gravel rocks.

All six 1280×720 captures met the 16.67 ms budget on the NVIDIA T500
using the Compatibility renderer. Worst P95 was 6.85 ms. The capture
exited successfully and emitted an ObjectDB leak warning during shutdown.

The gravel rocks are visible at all three sites in both palettes.
McEwen has the most convincing feathered edge, especially on the left.
Carquinez and Port Costa still have sections where the shoulder reads
as a narrow dark lip or an abruptly clipped strip. These chase views
do not cover the route endpoints, so endpoint taper remains visually
unverified.

### Contact and burnout follow-up

The 7.5 m terrain grid cannot resolve a 1.25 m shoulder across changes in
grade. Build the shoulder contact surface from the imported road edge
vertices, carrying road height across the gravel width and easing it back
to the carved terrain outside the gravel band. Verify both road edges at
the first, middle and last stations within the existing 0.02 m limit.
Keep surface classification and the coupe smoke-volume tuning in effect.

The standing RWD burnout must emit repeatedly from both rear tires and
emit zero front puffs at the tuned smoke volume. Compare the failure
against the old coupe yield to isolate the obsolete count threshold.

The follow-up passed all 126 Python tests and 26 Godot scripts. The
largest wheel-height step was 0.0094 m across both sides of stations
0, 231 and 461, below the 0.02 m limit. The terrain-only check verified
1,712 grid samples with a worst height error of 0.00039 m. The contact
mesh extends 3 m beyond the apron to blend into the original heightmap.
Godot built the road and terrain collision in 145.3 ms in the
wheel-height test. In `test_offroad`, the right-pair gravel stop was
38.55 m with 10.66° peak yaw.

An A/B run with the original burnout assertion and old coupe yield
(0.52) produced 0 front and 102 rear emissions and passed. The current
0.13 yield produced 0 front and 6 rear emissions under the same launch
conditions. The assertion now requires at least two emissions per rear
tire and zero front emissions, preserving the current smoke tuning.

The six follow-up captures ran on the NVIDIA T500 with VSync off.
Worst P95 was 7.41 ms against 16.67 ms. The gravel band reads more
evenly at all three sites, with a thin dark seam still visible near
the right-hand Carquinez bend in California Gold. The capture still
emits an ObjectDB leak warning at shutdown.

| Location | California Gold median / P95 | Last Light median / P95 |
| --- | ---: | ---: |
| Carquinez 45 | 5.69 / 7.41 ms | 5.65 / 7.33 ms |
| Port Costa 329 | 3.77 / 4.98 ms | 3.65 / 5.05 ms |
| McEwen 350 | 5.08 / 6.26 ms | 4.96 / 6.73 ms |

## Shoulder v4 acceptance

The render mesh joins the imported asphalt edge on both sides at every route
station. It widens with the drop from the asphalt, follows the rendered terrain
through the feather, and overlaps the terrain at its outer edge. Rows split at terrain triangle edges through the feather so the outer rim cannot bridge a crease. Both road ends have gravel runouts tapering down to the terrain. The gravel
opacity holds at the asphalt seam and falls through the terrain overlap. The
contact apron remains 1.25 m wide.

The route audit checks every mesh row for a terrain intersection within 5 cm at
the outer edge, checks the midpoint of each outer span for overlap, and checks every imported asphalt vertex for a matching apron vertex.
Capture the three largest geographically separated asphalt-to-terrain drops
in California Gold and Last Light at 1280×720 with VSync off. Each capture
must meet the 16.67 ms P95 budget.

### Shoulder v4 measurements · Dec 31, 2026

Godot 4.5.1 built a 7.342 km visual apron with 213,704 vertices and
379,840 triangles. The audit matched all 924 asphalt-edge vertices.
The 23,706 outer vertices sat 0.0300 m inside the terrain. The smallest
overlap at an outer-span midpoint was 0.0299 m. Both terminal runouts
passed the terrain check with 25 buried base vertices each.

The real-route pipeline rebuilt 7.322 km of centerline from 462 points
(23.0–201.6 m elevation). The road mesh has 924 vertices and 922 triangles.
The 7.5 m terrain grid has 353,082 vertices and 703,752 triangles, at
elevations from −38.0 to 273.9 m.

The mesh audit and captures use the terrain freshly built by the README pipeline. The cached checkout terrain differs by up to 8.02 cm and passed the same route-wide overlap audit, all 126 Python tests and 34 Godot runs including the 462-point arcade replay. The regenerated terrain passed the contact, gravel pull and McEwen exit checks, with a 9.4 mm maximum wheel step against 20 mm.

Measured 600 fixed-chase frames per palette and site after 45 warm-up
frames, at 1280×720 with VSync off on the NVIDIA T500. The Crockett images
use a matched profile view to show how the end of the asphalt meets the
ground. Worst fixed-chase P95 was 6.11 ms against 16.67 ms.

| Site | Chainage | Asphalt-to-terrain drop | California Gold median / P95 | Last Light median / P95 |
| --- | ---: | ---: | ---: | ---: |
| Port Costa approach (324) | 3,415.8 m | 3.170 m | [5.09 / 6.05 ms](art/shots/carquinez/shoulder-v4-port-costa-drop-gold.jpg) | [4.88 / 6.02 ms](art/shots/carquinez/shoulder-v4-port-costa-drop-last-light.jpg) |
| Crockett start (0) | 0.0 m | 2.341 m | [4.26 / 5.17 ms](art/shots/carquinez/shoulder-v4-crockett-start-gold.jpg) | [4.28 / 5.09 ms](art/shots/carquinez/shoulder-v4-crockett-start-last-light.jpg) |
| Carquinez descent (304) | 3,211.5 m | 2.197 m | [5.24 / 6.11 ms](art/shots/carquinez/shoulder-v4-carquinez-drop-gold.jpg) | [5.09 / 6.05 ms](art/shots/carquinez/shoulder-v4-carquinez-drop-last-light.jpg) |

Reproduce with `godot --path game --disable-vsync --resolution 1280x720 --script tests/capture_shoulder.gd`.
