# M3 slice 3 · Chassis powertrain

Use the [handling specification](handling-spec.md) at 120 Hz. Keep the
[existing pedals](m3-input.md), tire reaction and per-contact forces.
The torque knots describe steady full load including boost. Interpolate
between them and subtract the unspooled share during a transient. Couple
engine speed to the driven wheels with idle, launch clutch, redline cut
and a torque interruption during a shift. Match revs to the new ratio.
Start rolling in an appropriate gear. Support automatic and sequential
shifting, explicit reverse and an independent rear handbrake.

Distribute gearbox output 40/60 at equal wheel speeds. Bias torque toward
the slower side when speeds diverge, conserving total torque. Use the
specified power/coast locking percentages. Apply 65/35 service brakes
before individual ABS modulation. Regulate toward 12% braking slip above
walking speed and let the driver hold the car still. Test with TC off.

## Acceptance

- Check the engine curve, boost range and timing, gearing, rev limit,
  split and locking, braking and reset independently of the road.
- On level dry asphalt with the complete rigid body, time a full trigger
  from rest through 60 mph (4.2–4.8 s). Hold until speed settles in fifth
  (155–165 mph). Measure a separate full stop from 60 mph (34–38 m).
  Use physical drag and rolling resistance. Do not clamp road speed.
- Repeat the [three exits and lift](m3-three-exit.md) at 30/60/120 render
  FPS. Keep the same gate, approach, steering, trigger and grip settings.
  Run all existing Godot fixtures and the offline Python tests.

## Calibration

- A fresh chassis takes its wheel speeds from the incoming velocity.
  At full trigger the clutch engages over 0.55 s with a 1,400 rpm launch
  floor. Above 3,800 rpm a cold turbo supplies its full 32% share after
  0.32 s. Releasing the trigger bleeds full boost in 0.12 s.
- Automatic shifts use road speed converted to engine rpm. Upshift at
  6,600 under power and downshift below 3,000. This keeps wheelspin from
  causing repeated shifts. The limiter uses actual shaft speed. Shifts
  interrupt drive for 0.18 s. Reverse uses first gear at 35% request.
- The limited-slip model transfers torque progressively up to 10% relative
  speed difference. At full lock the maximum transfer is half the locking
  percentage times the input torque. Engine braking rises to 25 Nm on lift.
- Horizontal drag is 0.56 times speed squared in SI units. Rolling resistance
  is 0.012 times tire load, applied as opposing wheel torque. Set both and
  overrun to zero to isolate the original free-rolling tire test.
- Full brake requests 5,500 Nm total. ABS limits each substep's opposing
  torque above 1.5 m/s. Only tire force can spin a locked wheel back up.
  The rear handbrake bypasses ABS and requests at least 2,200 Nm per wheel.

## Verification · Dec 30, 2026

Run after the [asset import](../README.md#first-drive) using Godot 4.5.1.

```sh
godot --headless --path game --fixed-fps 120 -s res://tests/test_powertrain.gd
godot --headless --path game --fixed-fps 120 -s res://tests/test_straight.gd
godot --headless --path game --fixed-fps 120 -s res://tests/test_three_exit.gd
```

| Flat asphalt, ABS on, TC off | Target | Measured |
| --- | --- | --- |
| 0–60 mph from full trigger request | 4.2–4.8 s | 4.409 s |
| Top speed after 100 s in automatic | 155–165 mph | 160.91 mph |
| 60–0 mph | 34–38 m | 34.77 m |
| Equivalent mean deceleration | 1.0–1.1 g | 1.055 g |
| Mean braking slip, front / rear | 0.10–0.15 | 0.120 / 0.120 |

The car shifted up at 37.49, 62.76, 91.19 and 122.19 mph. Speed changed
by 0.001 mph in the final five seconds. The stop uses a fresh car rolling
at 60 mph, with slip sampled after the first half second down to 5 m/s.

### McEwen uphill

At the same 25 m gate on the 462-point, 7.322 km route, all four drives
entered at 20.573 m/s. Two passes at each of 30, 60 and 120 fixed FPS
agreed to the precision shown. Route data © OpenStreetMap contributors.

| Drive | Gate m/s | mph | Peak / mean grip | Peak offset | Peak sideslip | Shoulder ticks |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Cautious | 24.560 | 54.94 | 99.56% / 66.77% | 0.774 m | 4.54° | 0 |
| Smooth | 25.964 | 58.08 | 99.96% / 68.92% | 1.201 m | 4.36° | 0 |
| Early | 27.752 | 62.08 | 99.98% / 70.29% | 3.399 m | 3.45° | 17 |
| Lift replay | 24.790 | 55.45 | 98.36% / 67.21% | 1.473 m | 4.45° | 0 |

Smooth was the fastest paved exit. Early power gained 1.788 m/s over
smooth but spent 0.142 s on the shoulder. Lifting for 0.725 s recovered
pavement with the same steering trace. A physical controller playtest
is still needed to judge how early the driver can feel that warning.


## Re-verification after merging main (57b0348)

The chassis is the default drive. F3 switches to arcade and back, and F4
switches palettes. The four launch variants verify the mode and palette
HUD alongside the chassis gear, RPM, boost and ABS readouts.

The flat-asphalt results reproduced 4.409 s to 60 mph, 160.91 mph in
fifth and 34.77 m from 60 mph to rest. Mean front and rear braking slip
were both 0.120.

Two runs per drive at each of 30, 60 and 120 FPS reproduced gate speeds of
24.560 m/s cautious, 25.964 m/s smooth, 27.795 m/s early and 24.790 m/s
lift. With the terrain collider from main, the early pass was 0.043 m/s
faster than before the merge and still touched the shoulder for 17 ticks.
The 0.725 s lift kept all wheels on pavement.

The fixed McEwen view on the NVIDIA T500 met the 16.67 ms P95 budget at
1280×720 with VSync off and one shadow map. Gold measured 7.81 and
6.50 ms on repeat. Last Light measured 7.33 and 6.50 ms on repeat.

All 122 Python tests and 20 headless Godot checks passed. The arcade
route fixture finished all 462 points with 2.205 m peak horizontal error.
