# East Bay Backroads — design status

The proof of concept is one polished solo drive from Crockett through Port Costa toward Franklin Canyon. A first-time player should enjoy cruising beside the Strait. An experienced player should reach the end and immediately want another shot at a McEwen corner.

## Current direction

| Area | Decision | Where to look |
| --- | --- | --- |
| Scope | One real route, one fictional late-’90s turbo AWD coupe, chase view, quick restart. Prioritize a beautiful drive and steady 60 fps on James’s machine. | [Game design](docs/game-design.md) |
| Look | California Gold is the prototype default. Cel shading is the current working style. Last Light is the dusk showcase, with Marine Layer as the fog variant. | [Visual philosophy and frames](docs/visual-direction.md) |
| Feel | Quick steering, real momentum and enough power to overwhelm grip. The driver can feel a slide coming, catch it or deliberately hold it. | [Driving philosophy and playtests](docs/driving-feel.md) |

## What would convince us

- Drive the same uphill exit three times. A cautious exit costs speed, a smooth squeeze gives the best clean exit, and early full throttle demands a correction.
- In both sun and dusk, read the edge, crest and next bend from the chase camera. Check frame pacing through the whole drive.
- Spend half an hour driving without objectives. Can the driver explain a mistake, try a different line and reproduce the improvement?

The [art bible](docs/art-bible.md) holds the palette values and the [handling spec](docs/handling-spec.md) holds provisional tuning values.

## McEwen handling check · Dec 29

The [three-exit test](docs/m3-three-exit.md) passed twice each at 30, 60 and 120 FPS. At the same gate, cautious reached 57.04 mph and smooth reached 60.11 mph. Early full throttle reached 64.23 mph but put a wheel on the shoulder for 17 ticks. A 0.708 s lift kept the exit clean at 58.39 mph.

The [powertrain check](docs/m3-powertrain.md) repeats these exits with gears and boost and keeps 50 ms tire relaxation. A controller playtest is still needed to judge when the driver can feel the need to lift.

### Handling ease · Dec 31, 2026

`game/handling-ease` is based on `2306f6d`. Yaw inertia is 2,230 kg·m²,
down from 2,250, and aero load ramps in above 21 m/s. The eight-gate
slalom cleared every gate in 8.542 s on both builds. Worst gate error
fell from 1.234 to 1.229 m. Peak lateral grip at 15/25/35 m/s rose from
0.974/1.021/1.033 g to 0.975/1.027/1.073 g.

Prompt recovery caught 5/5 per direction from 8° through 45°. At 35° the
car settled in 0.608 s with 4.329 m of road use and 8.50° snapback.
The 0.30 s delay at 45° missed 5/5 per direction. McEwen's cautious,
smooth and early-power exits reached 24.562, 26.000 and 27.944 m/s.
Early power spent 29 ticks on the shoulder. A 0.725 s lift stayed paved
at 24.790 m/s. Both fixtures passed at 30, 60 and 120 render FPS.

All 126 Python tests and 35 headless Godot runs passed, including the
462-point arcade replay. Worst fixed-chase P95 across six palette/site
pairs was 7.15 ms against 16.67 ms at 1280×720 on the NVIDIA T500.
The [handling spec](docs/handling-spec.md) has the baseline comparison.
A physical controller playtest is still open.

## Docs / car-specs — light roadster archetype

On `docs/car-specs`, added `docs/cars/light-roadster.md`: a fictional light-roadster archetype inspired by the classic Japanese two-seat roadster (Mazda Miata NA), with sourced real stats (weight, power/torque, gearing, weight distribution, tire sizes, 0–60, braking, dimensions), translated into `docs/handling-spec.md` parameters, burnout/launch character, and interior notes for first-person cam. Sources cited. Branch not merged (James/CC control merges to main).

## Still open

Decide whether the first formal mode needs a timer, personal bests or a ghost, how much HUD it needs, and which assists feel right after driving. A fixed run length and a progression system are uncommitted.

Keep traffic, police, multiplayer, story, damage, a garage economy and continuous day/night or weather changes outside the proof of concept.

### Traction spectrum · Dec 30

On `m3/traction-spectrum`, the tire curve now retains a progressive post-peak
plateau through recoverable 15–45° slides. A mirrored recovery matrix passed
five times per direction at 30/60/120 FPS: road use was 0.423 / 1.199 / 2.783 /
4.324 m for 8/15/25/35°, with no snapback above 8.89°. Prompt 45° caught 5/5;
a 0.30 s delay missed 5/5. Continuous scrub/squeal, graduated asphalt smoke
and marks, four-tire utilization bars and additive rumble now read simulation
state only.

The three exits remain distinct at 24.560 / 25.997 / 27.874 m/s; early power
still uses 17 shoulder ticks and the 0.725 s lift stays paved at 24.790 m/s.
Gold slide performance was 4.34 ms median and 8.63 ms P95 on the T500. All
122 Python tests and 18 headless Godot tests passed. Five review captures,
telemetry sidecars and the 181-sample curve artifact are in
`docs/art/shots/carquinez/`. James should judge audio and rumble strength on a
physical controller before merge; this branch must not be merged by Codex.

### Longitudinal slip and launches · Dec 31

On `m3/burnout`, dry standing starts reached 15 m in 5.735 s at 35% trigger,
2.397 s at full trigger and 2.375 s with modulation. Peak rear slip fell from
3.040 at full trigger to 0.465 with modulation. Powered tires produce
screech, smoke and contact-path marks from longitudinal slip. The rear-drive
fixture spun only the rear tires with zero front drive torque.

The three McEwen exits stayed distinct at 30/60/120 FPS. Worst T500 frame
time was 7.52 ms P95 against 16.67 ms at 1280×720. All 122 Python tests
and 19 headless Godot game tests passed. The launch telemetry, screenshots
and checks are in [M3 longitudinal slip and launches](docs/m3-burnout.md).
A physical controller and listening pass remains open.

### Gravel shoulder and dry grass

On `world/shoulder`, a 1.25 m gravel apron follows each edge of the
Carquinez–McEwen asphalt and fades into the surrounding terrain. The grass
tufts have amber and straw tips with darker roots in California Gold and Last
Light. The [six matched chase views and measurements](docs/world-shoulder.md)
cover Carquinez, the Port Costa approach and McEwen. The worst T500 P95 was
8.63 ms against a 16.67 ms budget at 1280×720. All 122 Python tests and 23
headless Godot runs passed, including the full 462-point arcade replay.

### Gravel shoulder v2 (in progress, branch world/shoulder-2)

Widens and softens the shoulder blend so the apron reads as worn gravel rather
than a stripe, and makes the apron physically meaningful: gravel surface type
on the 1.25 m band, grip 0.75x asphalt, higher rolling resistance, dust puffs
plus crunch feedback, and a measurable one-wheel pull/drag. New tests in
`game/tests/test_tire.gd`, `test_gravel_apron.gd` and `test_gravel_pull.gd`;
updated `test_drift_fx.gd` and `test_traction_feedback.gd`. Capture numbers for
both palettes are recorded in `docs/world-shoulder.md` and still need Godot
headless runs.

### Smoke and screech under slip

On `fx/smoke-scale`, per-tire contact work scales smoke, tread marks and
screech. The rear-drive standing launch emitted 0 front and 112 rear puffs.
The smooth McEwen exit reached peak grip with at most two live puffs.
[Both captures and timing results](docs/fx-smoke-scale.md) are available.
Worst P95 was 6.20 ms against 16.67 ms at 1280×720 on the NVIDIA T500.
All 122 Python tests and 25 headless Godot runs passed, including the full
462-point arcade replay.

### Tire smoke by vehicle archetype

On `fx/smoke-physics`, tire smoke uses vehicle mass, rated power, tread
speed and slip work. In the same one-second burnout, the light roadster
emitted 28 puffs, the current coupe 34, and supercharged muscle 102.
Muscle puffs started 1.95× wider than the roadster's, with 27.2× the
integrated visible coverage. The
[matched Carquinez screenshots and timings](docs/fx-smoke-physics.md)
show 5, 10 and 44 live puffs respectively. Worst T500 P95 was 8.04 ms against
a 16.67 ms budget at 1280×720. All 122 Python tests and 29 headless Godot
checks passed, including the full 462-point arcade replay.

### Driving camera views

On `game/camera`, the right stick or right mouse drag looks around in both
chassis and arcade. Release returns the camera smoothly to its centered view.
C or R3 cycles Chase, Hood and the left-seat Driver eye placeholder. The
[four McEwen captures and timings](docs/game-camera.md) show all three views
and chase orbit. Worst T500 P95 was 5.99 ms against 16.67 ms at 1280×720.
All 122 Python tests and 24 headless Godot runs passed. The full 462-point
arcade replay matched the pre-camera trace. A physical-controller camera
check remains open.

### Cel-shaded tire smoke

On `fx/cel-smoke`, a 64-slot pool of outlined 3D puffs rises from the tire
contacts in white and lavender bands. The matched contact fixture emitted
zero front puffs in RWD. Muscle emitted 102 puffs to the roadster's 28 and
produced 27.3× the integrated coverage. Both Carquinez screenshots recorded
four live tread marks. Worst T500 P95 was 7.48 ms against 16.67 ms at
1280×720. All 122 Python tests and 26 headless Godot runs passed.
[Captures and verification](docs/fx-cel-smoke.md)

## Coordinator queue and known issues

### Integration queue · Dec 30

- **m3/offroad** merged in `853b46d`.
- **m3/pedals** is verified and queued for James/CC review.
- **m3/make-it-obvious** merged in `57b0348`.
- **m3/powertrain** merged in `7368a48` with gears, boost, 40/60 AWD and ABS.
- **style/last-light** merged in `4cede85` with the full F4 dusk preset.
- **style/drift-fx** is the final queue item. R3 integrates `4cede85` for CC/James review.

### Launch changes · Dec 30

**`m3/make-it-obvious`** branched from `071b583`. Normal launch starts on the first long straight in **CHASSIS · GOLD**. F3 restarts arcade and switches back to chassis. F4 changes palette live. Space brakes in both modes. The coupe uses 4 px ink and roadside objects use 2.5 px, fading over 120–300 m. See the [matched chase views, handling audit and verification](docs/m3-make-it-obvious.md).

First draw took 5.23–6.08 s including 59–60 ms for collision. Worst fixed McEwen P95 was 12.97 ms against 16.67 ms on the T500. All 122 Python tests, 22 headless Godot runs, GPU launch and both ink checks passed. Smooth stayed fastest on pavement at 60.11 mph. Early power still cost 17 shoulder ticks.

James should drive the default chassis before tuning. CC/James controls merges to main.

**Merged Dec 29, 2026** in `fec5bb0` from `m3/chassis`. Main now includes
the [chassis](docs/m3-chassis.md), [tires and steering](docs/m3-tires.md),
[braking and controller input](docs/m3-input.md), design docs and a single
directional shadow map. The [McEwen benchmark](docs/m3-performance.md)
recorded **10.35 ms P95** and **10.48 ms** on repeat at 1280×720 on the
NVIDIA T500. Both runs met the 16.67 ms target in a fixed F3 view.
Frame pacing over the full drive still needs a check.

### Completed queue

- **docs/polish** — Done. Updated the [README](README.md) and [coupe notes](docs/astra-coupe.md). Merged into main in `09d99a1`.
- **m3/tuning** — Done. Recorded the [three McEwen exits](docs/m3-three-exit.md) against the [handling ranges](docs/handling-spec.md). Merged into main in `f70d4a4`.
- **style/outlines** — Merged in `071b583`. Added car and roadside outlines and indigo cel shadows. Checked California Gold and Last Light chase views against the [dusk concept](docs/art/concepts/carquinez/mcewen-anime-cel-dusk-01.jpg).

### Style S1 review — Dec 29
- [Original ink and colored shadows](docs/style-spec.md#s1-review--dec-29-2026) established the baseline for the Dec 30 comparisons.
- McEwen fixed F3 worst P95 was 6.38 ms against 16.67 ms. Both GPU checks, eight headless Godot tests and 122 Python tests passed. Whole-drive pacing remains open.

### Style S2 review — Dec 30
- [Last Light and the dusk concept](docs/style-spec.md#s2-review--dec-30-2026) on `style/last-light`. Run `godot --path game -- --last-light`. California Gold remains the default.
- McEwen fixed F3 P95 was 6.29 and 6.20 ms on the quiet rerun. The initial run under load peaked at 18.90 ms P95. Both GPU checks, 11 headless Godot checks and 122 Python tests passed.
- R2 on `7368a48` keeps chassis and Gold as defaults. F3 toggles arcade. F4 switches the complete palette in either mode. [Gold](docs/art/shots/carquinez/chase-gold.png) → [Last Light](docs/art/shots/carquinez/chase-last-light.png) → [Gold return](docs/art/shots/carquinez/chase-gold-return.png) at McEwen 350. Both Gold PNGs matched a fresh render of main byte for byte.
- Quiet T500 at 0% GPU preflight, 1280×720 Compatibility, VSync off, 45 warmup and 600 timed frames per sample. Fixed chassis P95 against 16.67 ms was 6.66 / 6.27 ms Gold and 6.00 / 6.20 ms Last Light. Initial medians were 4.87 and 4.66 ms (205 and 215 FPS).
- R2 passed 122 Python tests, 15 headless Godot checks including the 462-point drive, both GPU style checks and the F4 capture. At 30/60/120 FPS, cautious and smooth stayed paved at 24.560 and 25.964 m/s. Early reached 27.795 m/s with 17 shoulder ticks. A 0.725 s lift kept the exit clean.

### Style S3 review — Dec 30

- [R3 drift frames and measurements](docs/style-drift-fx.md) combine the powertrain, full Last Light preset and drift effects. The default chassis emits smoke and marks on rear slip. Both modes have speed lines and FOV easing. `--no-drift-fx` disables all three effects.
- Quiet T500 at 1280×720, 45 warmup and 600 timed frames per sample. Gold drift P95 was 8.47 / 8.61 ms and Last Light was 9.01 / 8.82 ms. Fixed chassis P95 was 6.06 / 6.21 ms Gold and 6.09 / 6.20 ms Last Light. Worst quiet P95 left 7.66 ms under the 16.67 ms budget.
- All 122 Python tests and 21 headless Godot runs passed, plus both GPU style checks and the live F4 capture. The arcade drive finished 462 points at tick 52,228 with 2.236 m peak lateral error. At 30/60/120 FPS, cautious and smooth reached 24.560 and 25.964 m/s on pavement. Early reached 27.795 m/s with 17 shoulder ticks. A 0.725 s lift kept the exit paved at 24.790 m/s.

### Style / ambience — grass tufts · Dec 30

On `style/ambience`, MultiMesh grass tufts now line the road corridor (golden California Gold palette, vertex wind sway, alpha fade from 150 m to 0 by 230 m). Files: `game/scripts/grass.gd`, `game/assets/grass.gdshader`, `game/scenes/main.tscn`, plus one forwarding line in `game/scripts/main.gd`. Chase-cam CA Gold screenshot saved to `docs/art/shots/carquinez/ambience-gold.png`. Quiet T500 at 1280×720, VSync off, 45 warmup and 600 timed frames: median 6.08 ms, P95 8.22 ms against the 16.67 ms budget. All 122 Python tests pass; three-exit files untouched. Branch not merged (James/CC control merges to main).

### Docs / car-specs-2 — seven car archetype spec sheets

On `docs/car-specs-2`, added spec sheets in `docs/cars/` following the `docs/cars/light-roadster.md` template (sourced real stats, handling-spec translation, burnout/launch character, interior/FP notes, cited sources): `rally-sedan.md` (Subaru Impreza WRX STI), `gt-coupe.md` (Nissan 300ZX Z32), `sport-sedan.md` (BMW E39 M5), `rear-engine-sports.md` (Porsche 911 993/996), `v8-sports.md` (Chevrolet Corvette C5), `classic-pony.md` (Ford Mustang GT 5.0), `supercharged-muscle.md` (Dodge Challenger SRT Hellcat). One commit per car. Branch not merged (James/CC control merges to main).

### Docs / car-specs-fix — five car archetype spec sheets matched to refsheets

On `docs/car-specs-fix`, redid four sheets to match their refsheet inspirations and added one new sheet, all in `docs/cars/` following the `docs/cars/light-roadster.md` template (sourced real stats, handling-spec translation, burnout/launch character, interior/FP notes, cited sources): `gt-coupe.md` (Skyline GT-R R33/R34-like, AWD twin-turbo I6), `sport-sedan.md` (modern M3-like, RWD twin-turbo I6), `supercharged-muscle.md` (classic blown GT500-like 428 ci V8), `classic-pony.md` (1969 Mustang fastback-like 302 V8), `luxury-muscle.md` (AMG-like ~6.2 L V8 RWD luxury sedan). One commit per car. Branch not merged (James/CC control merges to main).

### Open checks

- Drive the full segment. Check for terrain covering the road, height changes off the shoulder and shadow detail in motion.
- Follow the [physical controller checks](docs/m3-input.md) from Port Costa onto McEwen. Capture intermediate HUD readings, braking to a stop and explicit reverse.

### Smoke volume · Dec 31

On `fx/smoke-volume` (branched from `main`, not merged), tire smoke for the
current coupe class is cut to ~25% of prior (~10 vs 34 puffs in the one-second
burnout fixture), front-wheel smoke is near zero in all RWD modes including
drift (front wheels smoke only under an AWD split), and the chase camera's
auto-return is ~3x slower (look held ~1.05 s after release, settles over ~3 s).
Cel look and muscle scaling are unchanged. Verified with
`tests/test_smoke_physics.gd`, `tests/test_drift_fx.gd` and
`tests/test_drive_camera.gd` (0 failures each). See docs/fx-smoke-physics.md
and docs/game-camera.md. James/CC control merges to main.

### Off-road braking · Dec 30

On m3/offroad, [one front tire on gravel](docs/m3-offroad.md) now stops
from 60 mph in 37.24 m vs 41.94 m. Both right tires on gravel reached
10.67° peak yaw vs 153.08°. All 122 Python tests and 17 headless runs passed.
McEwen repeated twice at 30/60/120 FPS. Cautious and smooth stayed paved at
24.560 and 25.964 m/s. Early reached 27.874 m/s with 17 shoulder ticks.
A 0.725 s lift stayed paved at 24.790 m/s. James to check shoulder recovery
with a controller before merge.

### Pedal response and ABS feedback · Dec 30

On m3/pedals, [controller pedal response](docs/m3-pedals.md) adds brake bite
and a smaller throttle response change. The canonical 60–0 stop stayed at
34.77 m. The response fixture measured 35.71 m and reached 95 percent of its
10.870 m/s² peak sustained deceleration in 0.258 s. Active ABS now shows an
orange HUD pulse and gives a short gamepad vibration pulse.

All 122 Python tests and 18 headless Godot runs passed. At 30/60/120 FPS,
cautious and smooth stayed paved at 24.560 and 25.997 m/s. Early reached
27.874 m/s with 17 shoulder ticks. A 0.725 s lift stayed paved at 24.790 m/s.
James should judge pedal shape and ABS pulse strength on a physical controller.

### Shoulder v3 — continuous wheel contact across the edge

Branch `world/shoulder-3` (from latest main, not merged). Fixes the sharp
transition where the gravel apron mesh floated above the carved terrain contact
surface, so wheels no longer drop at the apron edge:

- `tools/build_terrain.py`: apron band (road half-width + apron width =
  4.75 m) carved to road height exactly via new `--apron-offset-m 0.0` and
  `--apron-m 1.25`; the −0.05 m shelf resumes outside the band and blends to
  natural terrain out to the 30 m corridor.
- `game/scripts/gravel_shoulder.gd`: widened height blend across the full apron
  width (`smoothstep(0, 1, across)`) with clearance feathered to zero at the
  outer edge.
- `game/scripts/roadside.gd` + `roadside_mesh.gd`: sparse gravel rocks along
  the feathered outer edge, density tapering to zero at both route ends; grass
  at the edge from the existing `grass.gd` scatter. Apron stays visual-only,
  no collision.
- New `game/tests/test_wheel_height.gd`: wheel contact height step across the
  apron band ≤ 0.02 m at first/middle/last stations.
- New `tools/tests/test_build_terrain.py::ApronCarvingTests`: apron band matches
  road height exactly (real-data and synthetic).

Docs: `docs/world-shoulder.md` v3 acceptance section. Python suite
(`tools/tests/`, 126 tests) passes; `build_terrain.py --apron-m 1.25 --apron-offset-m 0.0`
reproduces the v2 mesh (353,082 vertices, 703,752 triangles, −38.0 m to 273.9 m).
Godot headless runs (test_gravel_shoulder, test_wheel_height, captures at
Carquinez 45 / Port Costa 329 / McEwen 350 in Gold and Last Light, P95 under
16.67 ms) are pending on the NVIDIA T500 — Codex verifies after the branch
lands; capture table in `docs/world-shoulder.md` to fill then.

### Shoulder v4 · Dec 31, 2026

`world/shoulder-4` is based on `2306f6d`. A variable-width gravel apron
joins all 924 asphalt-edge vertices and follows the terrain through the
grass feather. The audit measured 0.0300 m of overlap at 23,706 outer
vertices and at least 0.0299 m between them. Both road ends have graded
gravel runouts. The largest measured drop from asphalt to existing terrain
was 3.170 m at station 324 on regenerated terrain.

The 1.25 m wheel-contact apron passed with a 9.4 mm maximum height step
against the 20 mm limit. The [six matched screenshots and timings](docs/world-shoulder.md#shoulder-v4-measurements--dec-31-2026)
cover the three largest separated drops in California Gold and Last Light.
Worst fixed-chase P95 was 6.11 ms against 16.67 ms at 1280×720 on the
NVIDIA T500. All 126 Python tests and 34 headless Godot runs passed,
including the full 462-point arcade replay.
