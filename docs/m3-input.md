# M3 driving inputs

Implementation and acceptance plan for the [handling spec](handling-spec.md).
Apply the same controls to arcade and the default chassis. Preserve the positive-left
sign convention. Show applied steering percentage separately from road-wheel degrees.

| Action | Keyboard | Controller |
| --- | --- | --- |
| Steer | A / D | Left stick X |
| Throttle | W, hold Shift for 45% | RT / R2 |
| Service brake | Space or S | LT / L2 |
| Rear handbrake | Left Ctrl | South face button (A / Cross) |
| Reverse drive | Hold brake at rest | Hold brake at rest |

The handbrake and reverse bindings, modifier and brake curve are provisional defaults.
Brake overrides drive while moving. Holding the brake at rest engages reverse gear
(the HUD shows "R"); throttle then drives backward. Releasing the brake disengages
reverse immediately — holding brake alone holds the car in place, and throttle is
required to actually reverse. Keep handbrake independent so it can be used under
throttle.

## Implementation order

1. Write the input and stopping tests below. Move the three Space pushes in
   [the tire route fixture](../game/tests/test_tire_route.gd) to fixture-only impulses
   with matching wheel speed. Remove the Space push from play and update the HUD and README.
2. Sample keys and the connected pad every physics tick. Drop stale requests on
   disconnect, reset and mode change. Resolve each axis independently so keyboard
   steering works with analog pedals. Keep the last steering source for release.
3. Reuse [steering.gd](../game/scripts/steering.gd) once per tick. Rescale magnitude
   outside the 0.05 deadzone to 0–1, raise to 1.4 and restore sign. Preserve
   apply/return of 0.15/0.12 s on stick and 0.25/0.16 s on keys. Countersteer
   at 0.10 s per unit on stick. Preserve yaw and slip recovery authority.
4. Rescale RT above 0.03 and raise to 1.3. Open/close in 0.08/0.05 s per unit.
   Keep the 0.45 s keyboard throttle ramp. Use linear LT above a rescaled 0.03
   deadzone. Combine duplicate brake sources by maximum, clamped to 100%.
5. In arcade, brake toward zero. In chassis mode, supply wheel torque through the tire
   substeps for provisional 40/60 AWD and 65/35 service braking. Limit braking
   torque to oppose spin without reversing it. Apply handbrake only at the rear.
   Verify actual motion under RT with the provisional wheel torque.
6. Display post-curve, post-ramp throttle, service brake and signed steer in
   percent, plus separate reverse and handbrake indicators. Keep chassis wheel telemetry.

## Acceptance fixtures

At 120 Hz hold each raw input for one second. Check the displayed values
within one percentage point and verify smooth intermediate responses.

| Raw magnitude | RT | LT | Stick magnitude |
| --- | --- | --- | --- |
| 0% | 0% | 0% | 0% |
| 25% | 15% | 23% | 11% |
| 50% | 39% | 48% | 35% |
| 75% | 68% | 74% | 65% |
| 100% | 100% | 100% | 100% |

- Check exact deadzone boundaries, both stick signs, and release to zero.
  At 120 Hz full keyboard throttle takes 54 ticks. Full keyboard lock takes
  30 ticks. From neutral with 12° sideslip, opposite stick lock takes 12 ticks.
- At 0/20/40/60/80/100/120/150 mph check full lock of
  35/31/22/15/10/7/5/3.5° without slip. Check smooth interpolation between knots.
- On level ground brake from both directions with Space, S and LT separately.
  Hold for two seconds after stopping. Confirm no powered reversal or push.
  Verify rear-only handbrake torque, explicit reverse, unplug and reset.
- Repeat the [tire route checks](m3-tires.md) at 30/60/120 FPS. Run the
  offline Python suite and the arcade drive smoke test.
- Drive past Port Costa onto McEwen Road with a physical pad. Record at least
  three distinct intermediate readings per axis, both steering directions,
  and a stop under LT followed by explicit reverse. Capture the HUD. A synthetic
  sweep alone leaves this check open.

Route data © OpenStreetMap contributors.
