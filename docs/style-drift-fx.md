# S3 · Drift effects

Compare the [Last Light reference](art/concepts/carquinez/mcewen-anime-cel-dusk-01.jpg)
with the live chassis camera at McEwen. Keep the taillights, road edge and
next bend legible. Use original scalloped puffs with deep ink contours, warm
peach tops and a lavender lower band. Leave two broken, ink-brush tracks
along the actual rear contact paths, including on slopes.

## Behavior to test

- Sample each rear tire separately. Require contact, positive load, asphalt,
  worn asphalt or paint, at least 6 m/s forward and at least 9° absolute lateral
  slip (just past the 8° peak). No emissions on straight launches or loose ground.
  Stop drawing across contact breaks, teleports or grip recovery.
- Keep old effects in world space. Cap at 24 puffs and 160 tread segments
  per car. Smoke dissipates within 0.6 s and tracks within 3 s.
  Clear both on reset. Leave forces, inputs, scenery and shadows alone.
- Both chase cameras ease from their own resting FOV to at most +6° between
  18 and 25 m/s forward. Tapered streaks stay at the edges, behind the HUD.
  Slow driving and reverse return to a clean view. Arcade has no tire telemetry.
- Provide a launch switch to disable all three effects for comparisons.
  Run the [McEwen benchmark](m3-performance.md) and time a repeated
  active slide at 1280×720, VSync off, 45 warmup and 600 measured frames.
  Require P95 ≤ 16.67 ms. Capture frames outside the timed sample.

Road data © OpenStreetMap contributors.

## Review · 2026-12-30

| Smoke reference | Last Light · tick 32 | California Gold · tick 50 |
| --- | --- | --- |
| ![Dusk concept](art/concepts/carquinez/mcewen-anime-cel-dusk-01.jpg) | ![Dusk slide](art/shots/carquinez/drift-dusk-32.png) | ![Gold slide](art/shots/carquinez/drift-gold-50.png) |

Both chase views show the peach scallops, purple undersides and thin
ink outline in the reference. The game separates the two wheel paths
more clearly. The repeated puff silhouette is more regular than the
hand-drawn plume. The marks show through the spaces between puffs,
and the streaks leave the center clear.

The R3 chassis test starts 4 m past point 350 with 22° yaw relative to the road
and 26 m/s along it. Live tire forces determine the slide. At ticks
12, 32 and 50 the car reached 20.98°, 18.26° and 15.28° sideslip.
The last frame had 22 puffs, 50 tread segments and 65.01° FOV.
The HUD is hidden for capture only.

### R3 performance with main at `4cede85`

NVIDIA T500, Godot 4.5.1 Compatibility at 1280×720, VSync off and
120 Hz physics. Each launch started at 0% GPU utilization. Each sample
used 45 warmup and 600 timed frames. The fixed camera stayed at point 350.
Each slide run repeated the 54-tick maneuver with the powertrain and HUD
active. Smoke, marks and streaks were active for all 2,400 timed drift frames.

| View | Gold P95 ms | Last Light P95 ms |
| --- | ---: | ---: |
| Fixed chassis, first / repeat | 6.06 / 6.21 | 6.09 / 6.20 |
| Drift, first / repeat | 8.47 / 8.61 | 9.01 / 8.82 |

Worst quiet P95 was 9.01 ms, leaving 7.66 ms under 16.67 ms.
The initial back-to-back series peaked at 9.17 ms before adding idle
checks between launches. A separate Gold run with `--no-drift-fx`
reported 0/600 active frames. The route regression is headless and
does not measure full-drive frame pacing.

### Original performance before integrating main

Godot 4.5.1 Compatibility on NVIDIA T500 driver 621.47, 120 Hz physics,
1280×720, VSync off. Each row uses 45 warmup frames and 600 timed
frames. The profile repeats the start every 54 physics ticks, retaining
old trails to exercise the pool. All three effects were active in 600/600
frames in each enabled slide. FPS below is the reciprocal of median time.

| Run | Median ms | P95 ms | Median FPS |
| --- | ---: | ---: | ---: |
| Gold slide, effects disabled | 5.41 | 13.37 | 185 |
| Gold slide | 6.58 | 11.21 | 152 |
| Last Light slide | 5.95 | 9.06 | 168 |
| Gold fixed F3 | 5.00 | 7.30 | 200 |
| Gold fixed F3 repeat | 5.05 | 6.41 | 198 |

Gold median cost increased by 1.17 ms. Run-to-run variability makes
the lower enabled P95 inconclusive as a comparison. Each measured view
passed the 16.67 ms budget. These samples cover a single McEwen stretch.

### Reproduce

From the repository root with the imported M1 assets, run the checks below.
Append `-- --last-light` to the capture command for dusk. Append
`--last-light` or `--no-drift-fx` after `--profile` for the other profiles.
The profile exits with an error above budget or with insufficient active frames.

    godot --headless --path game -s tests/test_drift_fx.gd
    godot --path game --disable-vsync --resolution 1280x720 --fixed-fps 120 -s tests/capture_drift.gd
    godot --path game --disable-vsync --resolution 1280x720 -s tests/capture_drift.gd -- --profile
    godot --path game --disable-vsync --resolution 1280x720 -s ../tools/tests/profile_mcewen.gd

The chassis starts in Gold. F3 switches between chassis and arcade.
F4 switches the full palette in either mode. Only the chassis simulates rear slip.
Launching with `-- --no-drift-fx` restores both stock cameras.
