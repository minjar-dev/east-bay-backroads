# McEwen uphill exit

Automate [handling test 01](handling-spec.md) using the [three drives](driving-feel.md).
Use the right bend at zero-based M1 point 352, with a speed gate across the
road 25 horizontal metres down the outgoing segment. Use the real collision
meshes and the F3 chassis at 120 Hz. Route data © OpenStreetMap contributors.

Each run starts rolling at the same speed on the approach. Coast into the
same turn-in without braking. Replay the same stick input against road
position. Only the trigger changes. Wait for straight wheels, squeeze as
lock unwinds, or floor it under lock. The Dec 29 baseline used provisional
40/60 wheel torque. The [Dec 30 follow-up](m3-powertrain.md) uses gears
and boost. Keep the car setup fixed across passes.

## Acceptance

- Cross the gate on each attempt. Record speed, peak and mean tire utilization,
  peak absolute sideslip and maximum lateral displacement from the centerline.
  Check all four tires against their combined grip limit.
- Cautious and smooth must stay on pavement without correction. Smooth must
  beat cautious by at least 1 m/s. Early power must produce a distinct speed
  (at least 1 m/s apart) and cost enough road width to lose pavement.
- Verify the correction with an extra replay of early power followed by a
  lift. Require a paved exit with less road width used and a speed below
  smooth. This tests one effective correction, without claiming a minimum.
- Repeat each drive at least twice. Require the same pavement outcome,
  gate speed within 2%, peak offset within 0.10 m and mean and peak tire
  utilization within one percentage point. The speed gaps and line
  tolerances are fixture criteria for the qualitative design targets.

## Replay

Build and import the [README assets](../README.md) first. From the repository root run

```sh
godot --headless --path game --fixed-fps 120 -s res://tests/test_three_exit.gd
godot --headless --path game --fixed-fps 120 -s res://tests/test_three_exit.gd -- --sweep
godot --path game --fixed-fps 30 -s res://tests/test_three_exit.gd -- --capture
```

Repeat the first command at 30 and 60 fixed FPS. The second adds diagnostic
runs at 30–80 ms of tire relaxation in 10 ms steps. The acceptance checks
apply to the stock car. The last command prints the four chase image paths
under `user://` and overwrites those images on the next capture.

Start 22 m before the bend at 21 m/s. The approach climbs 2.80% and the
exit climbs 1.42%. Measure position along the horizontal exit direction
with zero at the bend. Apply 37% raw left stick from −13 to −10 m, hold
until −5 m and unwind to zero by +6 m. The right bend in map coordinates
turns left in the game because the route uses +Z north.

| Drive | Raw trigger |
| --- | --- |
| Cautious | Wait until +6 m, then full |
| Smooth | Squeeze from −5 to +6 m as the wheel unwinds |
| Early | Full from −10 m |
| Lift replay | Same early input, release from −7.5 to +7 m, then full |

## Dec 29, 2026 results

Godot 4.5.1, 462 points, 7.322 km. All runs reached the −10 m mark at
20.855 m/s. The two passes at each of 30, 60 and 120 FPS agreed to the
precision shown. Speed is interpolated at the gate. From −10 m through
the first tick across the gate, utilization is the maximum and arithmetic
mean of all four tires' force-to-capacity ratios. Offset is the largest
horizontal distance from the chassis center to the nearer road segment.
Shoulder ticks count any wheel on gravel or grass.

| Drive | Gate m/s | mph | Peak / mean grip | Peak offset | Peak sideslip | Shoulder ticks |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Cautious | 25.501 | 57.04 | 97.30% / 67.84% | 1.138 m | 4.54° | 0 |
| Smooth | 26.873 | 60.11 | 99.88% / 69.69% | 1.737 m | 4.43° | 0 |
| Early | 28.715 | 64.23 | 99.99% / 73.23% | 3.353 m | 3.46° | 17 |
| Lift replay | 26.102 | 58.39 | 96.38% / 68.68% | 2.311 m | 4.08° | 0 |

Smooth was the fastest clean exit. It gained 1.372 m/s over waiting.
Early power ran wide for 0.142 s. A 0.708 s trigger release kept the car
on pavement with the same steering and cost 0.771 m/s relative to smooth.
That lift is a planned correction before the edge.

Keep the 50 ms tire setting. At 30, 40, 50, 60, 70 and 80 ms, early power
spent 21, 20, 17, 13, 4 and 0 ticks on the shoulder respectively. All
other drives stayed paved throughout the sweep. The default distinguishes
the three inputs without changing handling on the rest of the road.
Repeat with gears and boost when available, then check whether a driver
can feel the warning and reproduce the lift on a controller.
