# Pedal response and feedback

## Plan · Dec 30, 2026

Keep the established 34–38 m dry 60–0 mph stop and the existing ABS target.
Improve controller response through exposed pedal curves, with the larger change
on the brake. Report commanded pedal output and steady deceleration at 20, 40,
60, 80 and 100 percent trigger travel. Measure time from brake application to
95 percent of peak sustained deceleration.

ABS intervention must be visible in the chassis HUD and provide a short gamepad
vibration pulse. The display must distinguish enabled ABS from active ABS.

The McEwen three-exit test remains a separate acceptance check at 30, 60 and
120 FPS. Cautious and smooth must stay paved, smooth must beat cautious, and
early full throttle must require road width or a lift.

## Results · Dec 30, 2026

The brake trigger uses a .72 exponent after its 3 percent deadzone. The
throttle exponent changed from 1.3 to 1.2, retaining its existing 80 ms open,
50 ms close and keyboard response timing.

| Trigger | Brake command before → after | Throttle command before → after | Measured deceleration after |
| --- | --- | --- | --- |
| 20% | 17.5% → 28.5% | 10.4% → 12.4% | 4.15 m/s² |
| 40% | 38.1% → 50.0% | 28.6% → 31.5% | 6.76 m/s² |
| 60% | 58.8% → 68.2% | 50.1% → 52.8% | 8.67 m/s² |
| 80% | 79.4% → 84.7% | 74.1% → 75.8% | 9.87 m/s² |
| 100% | 100% → 100% | 100% → 100% | 10.75 m/s² |

The canonical straight test stopped from 60 mph in 34.77 m. The pedal fixture,
which settles the suspension before assigning 60 mph and integrates velocity,
reported 35.71 m, 10.870 m/s² peak sustained deceleration and 0.258 s to first
reach 95 percent of that peak. Full pedal torque did not change.

ABS intervention was observed during the stop. The chassis HUD distinguishes
`ABS ready` from orange `ABS PULSE`, and a connected gamepad receives a short
18/35 percent vibration pulse while ABS intervenes.

The separate McEwen run passed at 30, 60 and 120 FPS with identical results.
Cautious reached 24.560 m/s and smooth reached 25.997 m/s, both paved. Early
full throttle reached 27.874 m/s with 17 shoulder ticks. A 0.725 s lift stayed
paved at 24.790 m/s.

Verification passed 122 Python tests and 18 headless Godot runs. A physical
controller playtest remains necessary to judge the pulse strength and pedal
shape in hand.
