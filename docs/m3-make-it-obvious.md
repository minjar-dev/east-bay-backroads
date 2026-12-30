# M3 · First drive and live comparisons

Dec 30, 2026 · Base 071b583 · Route © OpenStreetMap contributors

## Specification

- Normal launch and `--chassis` start the AWD chassis on the first long straight using the existing F3 pose. `--arcade` starts arcade at the route origin. F3 restarts arcade from chassis and enters chassis from arcade at driving speed. Build collision once per scene and time it separately from the first visible frame.
- Start in California Gold unless `--last-light` is supplied. F4 switches sky, fog, sun, pavement, hills and roadside colors together in either mode. Preserve the car and its motion on F4 and the palette on F3. Ignore key repeats.
- Show mode, palette, F3 and F4 destinations and Space brake on both HUDs. Keep the chassis telemetry.
- Use 4 px coupe and 2.5 px roadside ink with a smooth 120–300 m fade. Keep road and terrain free of ink.
- Leave handling unchanged. Compare it with the [handling targets](handling-spec.md) before James drives.

## Acceptance

Exercise launch flags, first spawn, F3/F4 round trips and HUD through headless input. Compare both palettes at the same McEwen chase pose before and after. Check ink on GPU, repeat three exits at 30/60/120 FPS and run the offline and Godot suites. Measure the [fixed McEwen view](m3-performance.md) against 16.67 ms P95.

## Handling audit · no tuning changes

The [targets](handling-spec.md) are provisional. James should drive the default chassis before any changes to grip, steering or power. Values below come from [chassis](../game/scripts/chassis.gd), [coupe](../game/scripts/coupe.gd), [tires](../game/scripts/tire.gd), [steering](../game/scripts/steering.gd), [controls](../game/scripts/controls.gd) and the [chase view](../game/scripts/chassis_view.gd).

| Area | Current | Target | Gap |
| --- | --- | --- | --- |
| Simulation | 120 Hz, interpolation, 9.81 m/s², 4 wheel rays | Same | None |
| Mass and geometry | 1,325 kg, 57/43, 2.52 m wheelbase, 1.48 m track, 0.50 m CoM, 0.315 m radius | Same | None |
| Front/rear suspension | 1.9/2.0 Hz, damping 0.65/0.70, 53.8/45.0 kN/m | 1.9/2.0 Hz, 0.65/0.70, ≈48/40 kN/m | Rates 12–13% higher because [corner mass and frequency set the rates](m3-chassis.md) |
| Moment rig | Roll 3.65°, pitch 2.18°, squat 1.74°, transfer 2,675 N | 3–5°, 2–4°, 1.5–3°, ≈2,580 N | Angles in range. Tilted contact points account for the 3.7% difference |
| Steering lock at 0/20/40/60/80/100/120/150 mph | 35/31/22/15/10/7/5/3.5° | Same | Extra authority follows slip and yaw under opposite lock |
| Steering input | Stick deadzone 0.05, exponent 1.4, apply/return/counter 150/120/100 ms. Keys 250/160 ms | Same | No automatic countersteer |
| Tires | μ 1.10, peak at 8° and 0.12 slip, exponent 0.92, 50 ms relaxation | 1.10, 7–9°, 0.10–0.15, 0.92, 30–80 ms | In range. Both curves follow spec, including 60/70% lateral/longitudinal residuals |
| Surface multipliers | Asphalt 1, worn 0.95, paint 0.90, gravel 0.60, dirt 0.55, grass 0.45 | Same | No worn or dirt patches on M1 |
| Throttle | Trigger 0.03 deadzone, exponent 1.3, 80/50 ms open/close. Keys 450 ms, Shift 45% | Same | None |
| Engine and AWD | 3,200 Nm total **wheel** torque at full input, fixed 40/60 | 2.0 L turbo, 360 hp, 508 Nm **engine** torque, 40/60 | No engine curve, boost, five-speed, clutch, rev matching or LSD. Wheel and crank torque cannot be compared directly |
| Braking | 4,600 Nm total, 65/35, rear handbrake | 65/35, 1.0–1.1 g, ABS at 0.10–0.15 slip | ABS absent, deceleration unmeasured. TC and stability control off |
| Vehicle performance | No instrumented runs for these metrics | 0–60 in 4.2–4.8 s, 60–0 in 34–38 m, 0.95–1.10 g lateral, 155–165 mph | Unverified with provisional power |
| Chase camera | 5.5 m back, 1.8 m up, fixed 60° | Same offset, 60–70°, 0.12–0.20 s smoothing, 0.35 m pullback, 2° roll limit, 6° anticipation | Dynamic camera work pending |
| Feedback | Speed, inputs, steer, slip, yaw, Hz and wheel telemetry | Also RPM, gear, g and audio cues | RPM, gear, g, engine and tire audio pending |

## Chase comparison

| Palette | 071b583 | This branch |
| --- | --- | --- |
| California Gold | [Before](art/shots/carquinez/m3-before-gold.png) | [After](art/shots/carquinez/m3-after-gold.png) |
| Last Light | [Before](art/shots/carquinez/m3-before-last-light.png) | [After](art/shots/carquinez/m3-after-last-light.png) |

[Capture script](../game/tests/capture_chase.gd) at point 350, 1280×720, camera (1271.879, 151.401, −1927.585), 60° FOV. Both builds use the same frozen chassis pose, so wheel loads read zero. The separate [arcade ink check](../game/tests/capture_style.gd) counted 2,251 darkened coupe pixels in both palettes and 13,772/13,975 roadside pixels in Gold/Last Light. [S1](style-spec.md#s1-review--dec-29-2026) counted 1,053 and 7,152/7,258 respectively. Road and terrain have no ink pass.

## Verification · Dec 30

Godot 4.5.1 Compatibility on the NVIDIA T500, driver 621.47, imported M1 assets. Engine time through the first drawn frame includes scene setup and rendering. It excludes asset import.

| Default launch | Scene ready | First draw | Collision setup |
| --- | ---: | ---: | ---: |
| First | 5.876 s | 6.079 s | 59.6 ms |
| Repeat | 5.027 s | 5.227 s | 59.1 ms |

The first implementation built all 703,752 terrain triangles on launch. That took 2.68 s for collision alone and 8.37 s to scene readiness. The shipped path uses the 498 × 709 carved grid for terrain and the same 922-triangle road mesh. It falls back to mesh collision if heights are absent. F3 reuses both colliders. [Terrain rays](../game/tests/test_terrain_contact.gd) at 1,712 off-road samples found a maximum error of 0.00039 m against the source grid, down from 0.07016 m with the imported mesh. Small changes in off-road contact are possible.

| Fixed McEwen view | Median ms | P95 ms | Repeat P95 ms |
| --- | ---: | ---: | ---: |
| Gold, first run | 9.74 | 12.97 | 12.91 |
| Last Light, first run | 4.95 | 6.63 | 6.57 |
| Gold, second run | 5.00 | 6.86 | 6.42 |
| Last Light, second run | 5.01 | 6.39 | 6.31 |

VSync off, 1280×720, 100 m shadows, one directional map, 45 warmup frames and 600 samples per pass. Other Godot processes were active during the first run. All production settings met 16.67 ms. The diagnostic four-split shadow comparison reached 18.26 ms on the first Gold run. Full-drive pacing and moving brush shimmer still need a driver check.

- 122 Python tests passed with real route data. All 22 headless Godot runs passed, including four [launch combinations](../game/tests/test_launch.gd), both F3/F4 directions, coast, mixed surfaces, power, reset, input, suspension, tire, terrain, roadside and arcade checks. The GPU launch and both ink checks also passed.
- The full arcade test finished at tick 52,228 over 462 points and 7.322 km. Peak horizontal error was 2.236 m. Route elevations span 22.95–201.56 m with 259.73 m cumulative climb. This automated drive uses the arcade controller.
- Two passes per drive at 30, 60 and 120 FPS reproduced 57.04 mph cautious and 60.11 mph smooth on pavement. Early throttle reached 64.25 mph with 17 shoulder ticks. Its gate speed rose 0.008 m/s from the [prior measurement](m3-three-exit.md) with the collider change. The 0.708 s lift kept all wheels on pavement at 58.39 mph. No handling parameters changed.

Run after the [README setup](../README.md). Repeat the launch check with `-- --arcade`, `-- --chassis --last-light` and `-- --arcade --last-light`. Append `-- --last-light` to each GPU command for dusk.

    godot --headless --path game --fixed-fps 60 -s tests/test_launch.gd
    godot --headless --path game --fixed-fps 120 -s tests/test_terrain_contact.gd
    godot --headless --path game --fixed-fps 60 -s tests/test_three_exit.gd
    godot --path game --disable-vsync --resolution 1280x720 -s tests/test_launch.gd
    godot --path game --disable-vsync --resolution 1280x720 -s tests/capture_chase.gd
    godot --path game --disable-vsync --resolution 1280x720 -s tests/capture_style.gd
    godot --path game --disable-vsync --resolution 1280x720 -s ../tools/tests/profile_mcewen.gd
