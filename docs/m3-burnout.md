# M3 longitudinal slip and launches

A straight launch can bog, spin, or hook up. The car should give a clear
tire cue when the tread outruns the road. The same force solver handles
longitudinal slip, lateral slides and their combination.

## Simulation

Use the existing wheel inertia, slip ratio, longitudinal force curve,
50 ms relaxation and friction ellipse. Keep 70% normalized force at 1.0 slip,
then taper to 60% at 2.0 and above to give severe wheelspin a traction cost.
In forward first gear, the automatic clutch can request up to 3,500 RPM
at full throttle. The request and the 1.12 s engagement ramp blend back to
the rolling calibration between 3 and 9 m/s. Wheel torque
comes from the engine, boost, clutch and gear ratio. Spin must follow from
the balance between drive torque and each wheel's grip, with no velocity
or wheel-speed injection. Keep the rolling powertrain calibration and
120 Hz physics. A 0% front share routes power and reads shaft speed from
the rear axle only. The stock car remains 40/60 AWD.

## Feedback

Measure tread overspeed in the requested drive direction at each loaded
pavement contact on a powered axle. Use the slip ratio with its 1.5 m/s
denominator floor to keep creep stable. Tire screech ramps from 0.12 to
0.55 slip. Smoke and marks ramp across 0.20–0.75. Forward
or reverse tread overspeed can qualify. Coasting, locked brakes, airborne
wheels and loose surfaces must produce no burnout trails. No minimum
chassis speed is required for smoke. Marks span actual contact movement.
Combine overlapping longitudinal and lateral effects per wheel in the
existing pools. Keep the higher lateral drift speed threshold and avoid
using burnout slip as a chassis sideslip or drift indicator.

## Acceptance

- From rest on dry level asphalt, compare 35% trigger, held 100% and a
  modulated trigger replay. Log each wheel's peak slip ratio, early
  torque-to-peak-grip demand, time above 0.20 slip, chassis sideslip and
  the 15 m gate time. Held full throttle must show more than 0.30
  drive slip and at least 0.10 s spinning while chassis sideslip stays
  below 3°. Low throttle must stay below 0.20. Modulation must reduce
  the time spent spinning and beat both held inputs to the gate.
- Compare dry with lower-grip ground at the same input. Verify the same
  system spins the rear tires when the front drive share is zero, with
  zero drive torque at the front. Check regular keyboard full throttle.
- Verify the audio cue and contact-path effects at low speed, their
  release and surface gating, and the existing lateral drift checks.
- Capture the live California Gold full-throttle launch and the clean
  hook-up on the real route at 1280×720. Record slip ratios and effect
  counts. Time 600 rendered frames with on-screen launch effects and
  check P95 against 16.67 ms. Repeat the McEwen three-exit regression
  twice each at 30, 60 and 120 fixed FPS.

## Verification

### Standing starts

The level-asphalt replay uses the normal trigger response. The modulated
run holds 93% raw trigger, then squeezes to full between 10 and 14 m/s.
The six runs matched at 30, 60 and 120 fixed FPS with 120 Hz physics.
Time above 0.20 counts ticks where any wheel crossed that ratio before
the 15 m gate. All six kept chassis sideslip below 0.001°.

| Input | Peak slip FL / FR / RL / RR | Time above 0.20 | 15 m |
| --- | --- | ---: | ---: |
| 35% trigger | 0.009 / 0.009 / 0.015 / 0.015 | 0.000 s | 5.735 s |
| 100% trigger | 2.946 / 2.946 / 3.040 / 3.040 | 1.550 s | 2.397 s |
| Modulated | 0.455 / 0.455 / 0.465 / 0.465 | 0.667 s | 2.375 s |
| W | 2.856 / 2.856 / 2.947 / 2.947 | 1.667 s | 2.457 s |
| 100% trigger, gravel | 3.430 / 3.430 / 3.586 / 3.586 | 1.967 s | 2.562 s |
| 100% trigger, rear drive | 0.011 / 0.011 / 8.524 / 8.524 | 2.592 s | 3.143 s |

Peak rear drive torque relative to peak grip was 0.23× at 35% trigger,
1.35× at full trigger and 1.16× modulated. Rear drive produced zero front
drive torque. A ratio above 1.0 means the tread exceeds road speed by more
than the slip denominator. At very low road speed that denominator is 1.5 m/s.

The stock straight test measured 4.234 s to 60 mph, 34.77 m from 60 to 0
and a 160.91 mph settled top speed.

### Real-road review

| California Gold frame | Time | Speed | Chassis sideslip | Slip FL / FR / RL / RR | Screech | Puffs / marks |
| --- | ---: | ---: | ---: | --- | ---: | --- |
| [Full throttle](art/shots/carquinez/m3-burnout-full-throttle.png) | 1.208 s | 6.023 m/s | −0.006° | 1.854 / 1.862 / 1.922 / 1.922 | 1.000 | 24 / 20 |
| [Hook-up](art/shots/carquinez/m3-burnout-hook-up.png) | 2.417 s | 15.042 m/s | +0.002° | 0.044 / 0.044 / 0.051 / 0.051 | 0.004 | 0 / 72 |

The road replay eases from 93% to 78% raw trigger between 7 and 9 m/s
to capture the release. The marks remain in the trail pool until they
fade. Review frames use an offset chase camera to expose the tires.
The profile uses the standard chase position.

The McEwen test repeated twice at each fixed FPS. Cautious and smooth
stayed paved at 24.560 and 25.997 m/s. Early power reached 27.874 m/s
and used the shoulder for 17 ticks. The 0.725 s lift kept the car paved
at 24.790 m/s.

The regenerated route measured 7.322 km with 462 points, 22.95–201.56 m
elevation and 251.0 m cumulative climb. The ribbon had 924 vertices and
922 triangles. The SRTM terrain had 353,082 vertices and 703,752 triangles
and ranged from −38.0 to 273.9 m. Both rebuilt binaries matched the assets
used in Godot. Road data © OpenStreetMap contributors.

### Frame time and checks

On the NVIDIA T500 in Compatibility at 1280×720 with VSync off, each run
warmed up for 45 frames and measured 600 consecutive frames and 600
frames with both smoke and marks visible.

| Run | GPU preflight | Replay median / P95 | Active FX median / P95 |
| --- | ---: | --- | --- |
| 1 | 0% | 3.94 / 5.61 ms | 3.97 / 5.86 ms |
| 2 | 100% | 4.34 / 7.52 ms | 4.11 / 6.92 ms |

Worst P95 left 9.15 ms under the 16.67 ms budget. All 122 Python tests
and 19 headless Godot game tests passed, along with the road/terrain
launch smoke test. The full arcade replay finished all 462 points at
tick 52,228 with 2.236 m peak lateral error. The screech envelope was verified in the low-speed
FX test and capture telemetry. Physical controller feel and audio
balance still need a listening playtest.

Run the launch and capture from the repository root after importing the
route assets. Drop the fixed FPS argument and add the profile switch to
measure wall-clock frame times.

```powershell
godot --headless --path game --fixed-fps 120 --script tests/test_burnout.gd
godot --path game --fixed-fps 120 --disable-vsync --resolution 1280x720 --script tests/capture_burnout.gd
godot --path game --disable-vsync --resolution 1280x720 --script tests/capture_burnout.gd -- --profile
```
