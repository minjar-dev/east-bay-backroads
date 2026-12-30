# Mixed-surface handling · Dec 30

Keep dry handling and the four independent force budgets. At 120 Hz on level
ground, hold the front right, right pair or all four on gravel throughout
a 60 mph ABS stop. Measure path to 0.05 m/s and peak heading deviation.
Target one-wheel distance within 15% of dry and yaw below 10 degrees.
Compare total lateral tire force at 8 degrees of pure slip under static
57/43 loads. Retain at least 90% with one off. Require progressive costs
and lower coast speed on loose ground. Preserve the McEwen three-exit check.

## Results · Dec 30, 2026

The force limit already applied independently. The original split in peak
forces under ABS produced large yaw, especially with two wheels off.
Rolling resistance was identical everywhere. Gravel, dirt and grass now
add .035, .050 and .070 to the rolling coefficient at each loose wheel.
The revised grip factors in the handling spec keep a smaller force imbalance.

| Surface | Stop m before → after | Peak yaw ° before → after | Lateral N before → after | Speed after 2 s coasting, m/s after tuning |
| --- | --- | --- | --- | --- |
| Dry | 34.77 → 34.77 | 0 → 0 | 14197 → 14197 | 25.417 |
| FR gravel | 41.94 → 37.24 | 15.01 → 6.40 | 12594 → 13516 | 25.234 |
| Right pair gravel | 51.52 → 38.55 | 153.08 → 10.67 | 11357 → 12990 | 25.106 |
| All gravel | 56.08 → 41.33 | 0 → 0 | 8518 → 11783 | 24.783 |
| All grass | 73.60 → 45.44 | 0 → 0 | 6388 → 10647 | 24.150 |

Run `godot --headless --path game --fixed-fps 120 -s res://tests/test_offroad.gd`.
The right pair must stay within 15° of straight. Lateral force is a separate
steady tire measurement. The stop uses fixed surface assignments to isolate
brake response. Check steering back over the real shoulder by hand.
