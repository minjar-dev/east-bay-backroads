# M3 slice 2 · tire forces and steering

Wheel velocity includes angular motion at the contact patch. Local X in the
tire solver means forward and Y means right. Positive steering turns left.
The signed longitudinal ratio is (radius × angular speed − forward speed)
divided by absolute forward speed, with a 1.5 m/s denominator floor. The
lateral angle uses the same floor for stable low-speed and reverse motion.

The two spec curves are piecewise linear. Equal peak coefficients make the
normalized friction ellipse a unit circle. Both demands share that budget
before 50 ms relaxation. Each tick uses eight wheel substeps, applying the
mean force at the contact point and the corresponding reaction to the wheel.
At zero load the filtered force clears while spin persists. Default inertia
is 1.3 kg·m². Grip scales with normal load to the power 0.92 relative to
one quarter of static weight. These defaults are exported on the chassis.

The current route uses asphalt, approximate stripe distances from the road
centerline, a 1 m gravel shoulder and grass beyond. Worn asphalt and dirt
are available via collider surface metadata ("worn" and "dirt"). The
route has no authored patches for those two materials.

Steering uses the spec's speed knots, input ramps, deadzone and stick curve.
For opposite lock, extra authority grows between 7° and 25° sideslip and
0.1 to 1 rad/s yaw magnitude. It never adds steering without driver input.

## Verification

Run after the README asset build. Road data © OpenStreetMap contributors.

```sh
godot --headless --path game --fixed-fps 120 -s res://tests/test_tires.gd
godot --headless --path game --fixed-fps 120 -s res://tests/test_tire_route.gd
```

Repeat the route test at 30 and 60 fixed FPS. It exercises the default chassis, three
forward pushes, right lock, wheel spin, the shoulder transition and reset.
The slice 1 torque and coast fixtures disable tires to isolate suspension.
Forward impulses run only in the fixture. See [input checks](m3-input.md)
for provisional powered driving and braking.
