# M3 slice 1 · chassis and suspension

The body origin is the center of mass. Front and rear contact stations are
1.0836 m ahead and 1.4364 m behind it. Each spring uses its static corner
mass and target frequency, with k = m(2πf)² and c = 2ζm(2πf). This prioritizes
1.9/2.0 Hz over the approximate rates, giving 53.8/45.0 kN/m. Droop equals
static sag. A progressive stop adds stiffness after 95 mm of bump travel.

With all four wheels in reach, equal and opposite axle corrections soften
pitch stiffness by 43% to meet the pitch target. No load is added based on
acceleration. Ground-normal forces at ray hits produce the moments. The
wheel array order is FL, FR, RL, RR. Hub rotation is visual only.

## Checks

Run after the README asset build. Road data © OpenStreetMap contributors.

```sh
godot --headless --path game --fixed-fps 120 -s res://tests/test_chassis.gd
godot --headless --path game --fixed-fps 60 -s res://tests/test_coast.gd
godot --headless --path game -s res://tests/test_roadside.gd
```

Godot 4.8 headless measured 0.500 m static height, 7,409 N front load,
2.18° pitch under a 1 g equivalent braking moment, 1.74° squat at 0.8 g,
and 3.65° roll at 1 g. The level estimate is 2,579 N of transfer.
With pitch, the rays move the support points relative to the mass center.
Moment balance at those points predicted and measured 2,675 N.
These are applied moments in a rig, not braking or cornering performance.

At 30, 60 and 120 fixed render FPS, the route test coasted 16.82 m and
crossed 8.99 m sideways with 120/120 loaded wheel samples at the end on
terrain. This checks the short coast only. Full handling acceptance needs
the later tire and drivetrain slices plus driver evaluation.
