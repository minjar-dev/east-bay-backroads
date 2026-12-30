# M3 slice 3 · traction spectrum and feedback

Status: design handoff for `m3/traction-spectrum`, after slice 2 tires.
This slice widens the useful region beyond peak grip without adding a drift
mode. The same tire model must support a clean line, a small rotation, a held
slide and a catch. Keep the stock car, road, 50 ms tire relaxation and 120 Hz
physics fixed unless a test below explicitly varies them.

## Driver outcome

The car warns before it lets go, rotates progressively after the peak and
keeps enough lateral authority for a deliberate catch. A 15–25° slide should
be recoverable with timely countersteer and measured throttle. At 35–45° the
car may still recover, but it should demand more road and punish a late or
held correction with snapback or a spin. Feedback must explain the state
without requiring the telemetry overlay.

Do not rotate velocity, clamp yaw, enter a scripted drift state or change tire
force in response to presentation cues. Feedback reads the simulation only.

## Lateral force target

Plot pure lateral demand at zero longitudinal slip as absolute slip angle
against normalized lateral force. Test both signs; magnitudes must match.
Use piecewise-linear interpolation between these knots:

| Slip angle | 0° | 2° | 4° | 6° | 8° | 10° | 15° | 20° | 30° | 45° | 60° | 90° |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Normalized force | 0.00 | 0.40 | 0.72 | 0.93 | 1.00 | 0.98 | 0.91 | 0.85 | 0.78 | 0.70 | 0.65 | 0.60 |

This is the approved shape already recorded in the
[handling specification](handling-spec.md). Slice 3 proves it in the car and
changes a knot only when a recovery result shows a specific failure. Preserve
the 8° peak, a monotonic post-peak fall, at least 0.78 normalized force at 30°
and at least 0.70 at 45°. Combined acceleration and braking must continue to
share the friction ellipse; the curve is not permission to exceed capacity.

Acceptance for the curve plot:

- Sample every whole degree from −90° to +90° at the static reference load on
  dry asphalt, with zero longitudinal slip and tire relaxation bypassed only
  for this pure-function plot.
- Overlay the knot values and mark 8°, 15°, 25°, 35° and 45°. Error at each
  knot is at most 0.005 normalized force; the two signs differ by at most 0.5%.
- Save the plotted data as test output and a review image under
  `docs/art/shots/carquinez/`. Label axes and the car/tire revision.

## Recovery fixture

Use a level, dry-asphalt fixture wide enough that leaving the lane is a result,
not a collision. Begin in third gear with settled suspension, zero steering
input and the velocity/yaw state required for the target chassis sideslip.
Hold the target state for 0.25 s, then give control to the replay. The replay
countersteers toward the velocity vector, uses 35% throttle while the angle is
falling, unwinds through 5° and finishes straight. It must not use brakes,
handbrake, reset or stability control. Run the mirrored direction as well.

| Start speed | Start angle | Expected result | Settle gate | Maximum road use |
| ---: | ---: | --- | --- | ---: |
| 15 m/s | 8° | Clean return; no visible smoke plume | under 3° in 1.0 s | 1.5 m |
| 20 m/s | 15° | Easy, repeatable catch | under 3° in 1.5 s | 2.5 m |
| 25 m/s | 25° | Recoverable power slide | under 5° in 2.0 s | 4.0 m |
| 25 m/s | 35° | Hard recovery; driver uses most of the road | under 7° in 3.0 s | 6.0 m |
| 25 m/s | 45° | Boundary case: catch or spin is input-timing dependent | no mandatory settle | record |

A successful return crosses a gate 35 m ahead facing within 5° of the fixture
axis, with chassis sideslip under the settle gate, all wheels in contact and
no sign change above 12° after the first catch. That last condition detects
snapback. For 8–35°, require five of five successes in both directions at 30,
60 and 120 fixed FPS. Gate time and peak lateral displacement must agree within
2% and 0.10 m across repeats. The 45° case passes when a prompt replay can
recover at least three of five times and a version delayed by 0.30 s spins or
misses the gate at least three of five times. This preserves consequence.

Also run coast-only and full-throttle variants at 25°. The measured replay
should beat both in recovery rate or road use; otherwise throttle is not a
meaningful balancing tool. Print start speed/angle, peak yaw, peak/mean tire
utilization, maximum displacement, settle time, snapback angle and outcome.

## Feedback language

Presentation uses the maximum driven-axle tire utilization and the greater
rear slip angle, smoothed on entry and release. Thresholds overlap so the
driver receives warning before breakaway. Loose surfaces use their own surface
sound and do not emit asphalt smoke or tread marks.

| State | Physical region | Tire audio | Visual | HUD utilization | Controller |
| --- | --- | --- | --- | --- | --- |
| Loaded | 70–90% utilization or 4–7° | Low scrub, rises continuously | No smoke; no tread | Cool bar, 0–70% width; amber from 70% | Very light high-frequency texture, optional |
| At limit | 90–100% or 7–10° | Scrub becomes a clear squeal; pitch rises | First intermittent wisps after 8° | Amber 70–95%, then red edge pulse | 0.08–0.16 low motor, proportional to excess |
| Sliding | over 10° with contact and speed over 6 m/s | Squeal broadens; volume follows slip, not speed alone | Smoke density ramps 10–30°; paired marks follow rear contacts | Red 95–100%; peak marker holds 0.4 s | 0.14–0.28 low plus 0.04–0.10 high; left/right bias follows axle side |
| Recovering | angle and utilization falling | Squeal releases over 0.15–0.25 s | Smoke stops spawning promptly; old puffs/marks age normally | Color returns without flicker | Fade within 0.20 s; no pulse on a clean catch |

The HUD element is a compact four-tire utilization display, ordered FL/FR
over RL/RR, with color plus fill so it remains readable without color. It is
telemetry for development, not an arcade drift score. Show it in the chassis
view; the clean capture may hide numeric diagnostics but must retain the four
bars for feedback review.

Audio needs at least two continuous layers: scrub before the peak and squeal
after it. Crossfade across 7–11° and modulate by utilization so a loaded front
axle and a sliding rear sound different. Avoid retriggered one-shots. Smoke
emission rate, puff size and opacity increase smoothly between 10° and 30°;
cap above 30° and retain the existing pools and performance budget. No smoke
below 8°, during straight wheelspin or from gravel/grass.

Rumble is additive to the existing ABS pulse and must not mask it. Provide a
master strength setting and disable it when no controller is connected. A
constant-radius run at 80% utilization should be distinguishable from a 15°
rear slide with eyes closed, but neither may saturate both motors.

## Review captures

Capture the same California Gold chase camera, road location, exposure and
1280×720 output for all frames. Keep the car and road edge visible. Commit the
images and a short sidecar note with speed, chassis sideslip, four tire angles
and utilizations.

1. `m3-traction-loaded.png` — 6°/about 85%, audible scrub, amber bars, no smoke.
2. `m3-traction-breakaway.png` — 9–10°/near peak, first wisp and red edge cue.
3. `m3-traction-slide.png` — 20–25°, sustained but recoverable, graduated smoke
   and two contact-path marks.
4. `m3-traction-recovered.png` — same replay 0.5 s after the catch, bars falling,
   no new smoke and the exit still legible.
5. `m3-traction-three-exit.png` — cautious, smooth and early-power exit frames
   as a three-panel comparison with the same crop and telemetry bars.

The existing [drift-effect captures](style-drift-fx.md) are the smoke-style
reference, not proof of graduated intensity: they record 15.28–20.98° only.

## Three-exit regression

Re-run the stock [McEwen uphill exit](m3-three-exit.md) twice at 30, 60 and
120 fixed FPS after every traction or feedback change. Preserve all existing
criteria and report the four rows. In particular:

- Cautious and smooth remain paved; smooth is at least 1 m/s faster.
- Early power is at least 1 m/s distinct and reaches the shoulder.
- The lift replay stays paved, uses less road than early power and is slower
  than smooth.
- Feedback must be visibly and audibly distinct: cautious stays mostly cool,
  smooth reaches amber without a sustained plume, and early power reaches the
  red/slide cues before leaving pavement. The lift replay must show the cues
  releasing as grip returns.

If the numerical exits remain distinct but a blind tester cannot name which
run was early power from feedback alone, the slice is not accepted.

## Done

- Curve plot and raw samples committed.
- Recovery matrix passes, including mirrored and frame-rate runs; telemetry is
  printed with sanity numbers.
- Tire audio, graduated smoke/marks, four-tire HUD and controller rumble follow
  the state table and can each be disabled for comparison.
- Five review captures and sidecars are committed.
- Three-exit regression remains distinct and its results are appended here by
  the implementation owner.
- Road data shipped with the captures retains “© OpenStreetMap contributors”.

## Implementation note · Dec 30, 2026

The first recovery run with the approved curve passed the 8° and 15° road-use
gates, but used 4.54 m from 25°, 7.94 m from 35°, and reached the 45° gate
misaligned. Slice 3 therefore raised the post-peak knots, as permitted above,
while retaining the 8° peak and a monotonic fall: 10° .995, 15° .98, 20° .96,
30° .92, 45° .86, 60° .74 and 90° .60. The verified recovery matrix below is
the acceptance check for this revision.

## Verified results · Dec 30, 2026

The pure-function artifact contains 181 samples from −90° through +90° and
all 12 revised knots. Both signs match exactly and every knot error is below
0.005 normalized force. The labeled plot and CSV are in
`docs/art/shots/carquinez/m3-traction-curve.*`.

The mirrored recovery fixture passed five of five repeats in both directions
at 30, 60 and 120 fixed FPS. Representative prompt results were:

| Start | Road use | Settle | Peak / mean use | Snapback | Gate heading |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 8° | 0.423 m | 0.192 s | .950 / .191 | 3.25° | 0.15° |
| 15° | 1.199 m | 0.292 s | .972 / .277 | 3.28° | 0.30° |
| 25° | 2.783 m | 0.458 s | .995 / .556 | 4.75° | 0.64° |
| 35° | 4.324 m | 0.608 s | .996 / .713 | 8.89° | 1.43° |
| 45° | 6.381 m | 0.875 s | .999 / .834 | 10.81° | 3.86° |

Prompt 45° recovered five of five; delaying the same replay by 0.30 s missed
the heading gate five of five. At 25°, 35% throttle settled in 0.458 s versus
0.492 s coasting and 0.500 s at full throttle. Repeats were deterministic to
the printed precision, inside the 2% / 0.10 m gates.

The three-exit regression passed twice: cautious 24.560 m/s and smooth 25.997
m/s stayed paved; early power reached 27.874 m/s with 17 shoulder ticks; the
0.725 s lift stayed paved at 24.790 m/s. The T500 Gold slide profile measured
4.34 ms median and 8.63 ms P95 over 600 active frames, leaving 8.04 ms under
the 16.67 ms budget. Python reported 122/122 tests passing. The headless Godot
suite reported 18/18 after making the route material fixture deterministic.
