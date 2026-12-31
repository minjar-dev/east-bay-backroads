# East Bay Backroads — Vehicle Handling Specification
Version: 0.1 (filed Dec 29, 2026; from ChatGPT/Astra design session with James)
Status: Approved creative direction, provisional tuning values
Primary reference: GTA V Karin Sultan RS Classic — maneuverability, looseness,
recoverability, plus greater mass, acceleration, throttle demand, consequence.

## Core principles
Responsiveness, weight/momentum, freedom to slide/countersteer/recover,
consequence for excess speed, mastery, consistency. Driving intrinsically
entertaining without objectives. Reference qualities: GTA V steering/recovery,
GTA IV mass/suspension, Forza Horizon throttle/drivetrain, CarX countersteer,
Assetto Corsa weight transfer/tires. Original implementation/tuning.

## Nuance definition
Small input/state/geometry differences -> perceptible consistent behavior.
Required: weight transfer, progressive tire grip curve, combined tire forces
(friction ellipse), partial-throttle control, speed-sensitive steering,
inducible/sustainable/correctable oversteer, understeer, countersteering,
suspension pitch/roll, elevation effects, drivetrain balance, engine/boost.
Key region: transition between max grip and controlled slide.

## Architecture
Force-based rigid chassis, 4 independent raycast/shape-cast wheels:
contact/normal, suspension compression+velocity, normal load, local
longitudinal/lateral velocity, wheel angular velocity, slip ratio, slip angle,
combined tire forces, drive/brake torque at contact points.
120 Hz physics target (60 min w/ substeps), fixed timestep, interpolation,
SI units, g=9.81. No scripted drift states / velocity rotation hacks.

## Benchmark vehicle
Fictional late-90s turbo AWD Japanese coupe. 1325 kg, 2.0L turbo,
360 hp, 508 Nm, AWD 40/60, weight 57/43, wheelbase 2.52 m, track 1.48 m,
CoM height 0.50 m, tire radius 0.315 m, 5-speed, LSD.
Targets: 0-60 4.2-4.8 s, 60-0 braking 34-38 m, 0.95-1.10 g lateral,
top speed 155-165 mph, brief controllable launch traction loss.
Personality: nose-heavy on excess entry, lift-off rotation, power
understeer AND power oversteer possible, pulls out of slides, snapback
risk on excess countersteer.

## Steering
Max road wheel 35 deg; speed-sensitive max angle: 0mph 35, 20:31, 40:22,
60:15, 80:10, 100:7, 120:5, 150:3.5 (smooth interp). Extra authority
during significant oversteer scaled by sideslip/yaw. Controller deadzone
0.05, exponent 1.4, apply 0.15 s, return 0.12 s, countersteer 0.10 s.
Keyboard apply 0.25 s, return 0.16 s.

## Tires
Peak mu 1.10 dry; peak lateral slip 7-9 deg; peak longitudinal slip
0.10-0.15; sliding grip 75-85% peak; high-slip residual 60-70%;
load sensitivity exponent 0.92; relaxation 0.03-0.08 s.
Lateral curve (deg->norm): 0:0, 2:.40, 4:.72, 6:.93, 8:1.0, 10:.98,
15:.91, 20:.85, 30:.78, 45:.70, 60:.65, 90:.60.
Longitudinal curve (slip->norm): 0:0, .03:.45, .06:.76, .10:.98,
.12:1.0, .20:.95, .40:.85, .70:.76, 1.0:.70.
Dec 31, 2026 · [Launch verification](m3-burnout.md) extends the severe
longitudinal overspeed curve to .60 at 2.0 slip and above.
Combined: friction ellipse. Surfaces: dry asphalt 1.0, worn .95,
paint .90, gravel .83, dirt .79, grass .75; per-wheel transitions.
The shoulder v2 retune (2026-12-31) sets extra rolling resistance to .115
on gravel and .130 on grass. Gravel grip keeps mixed-surface braking yaw
below 15 degrees, while the rolling resistance produces at least 2 degrees
of pull in the two-second, one-wheel gravel coast check.
Dec 30, 2026 · [Split braking results](m3-offroad.md) supersede .60/.55/.45
after excessive yaw on gravel.

## Suspension / weight transfer
Front 1.9 Hz, rear 2.0 Hz; damping ratio .65/.70; ~48/40 kN/m;
roll 3-5 deg @1g, pitch 2-4 deg braking, squat 1.5-3 deg.
Yaw inertia drops from 2,250 to 2,230 kg·m² around the chassis up axis.
Validate load transfer dFz = m*a*h/L (~2,580 N at 1 g braking).

## Speed-scaled downforce

Apply 1.1 × speed × max(0, speed − 21) newtons along the chassis down
axis through the center of mass. The suspension carries the added load
through the existing wheel contacts and tire curves. The force adds 110 N
at 25 m/s and 539 N at 35 m/s. The 21 m/s onset keeps low-speed rotation light
and preserves the difficult end of the slide-recovery spectrum.

## Engine / throttle / drivetrain / braking
Throttle exponent 1.2, deadzone .03, open .08 s close .05 s; keyboard
ramp .45 s, partial-throttle modifier 45%. Torque curve Nm: 1000:140,
2000:230, 3000:370, 4000-4500:508, 5000:500, 5500:465, 6000:427,
6500:390, 7000:350, 7200:325. Idle 900, redline 7200, boost onset
2800, full 3800, buildup .25-.45 s. Gears 3.17/1.89/1.30/0.97/0.74,
final 4.11, efficiency 85%, auto+sequential manual, rev match.
AWD 40/60, diff locking front 20/10, rear 45/20, center 30 (power/coast).
Braking 1.0-1.1 g, bias 65/35, ABS target slip .10-.15, handbrake rear.
Controller brake response uses a .72 exponent after the .03 deadzone.
Dec 30, 2026 · [Pedal measurements](m3-pedals.md) supersede the original
1.3 throttle exponent and linear controller brake response.

## Slides
Sideslip: 0-3 stable, 3-7 aggressive, 7-12 rotation, 12-20 power slide,
20-35 sustained drift, 35-50 hard recovery, 50+ spin risk. Unified model,
no drift mode. Initiation: power/lift-off/handbrake/weight transfer/
Scandinavian flick/trail braking/engine braking. Optional subtle
countersteer assist 10-15%, adjustable; no auto drift/spin prevention.
Air control 2/10, minimal.

## Assists / input / camera
ABS on, TC low/adjustable (test TC off first), stability off, subtle
countersteer assist, speed-sensitive steering, auto trans/clutch/rev-match.
Keyboard: progressive ramps, partial-throttle modifier, handbrake, reset.
Camera: 5.5 m behind, 1.8 m height, FOV 60->70 (35->120 mph), smoothing
.12-.20 s, pullback .35 m, roll max 2 deg, corner anticipation 6 deg.
Audio priority: engine, tire scrub/squeal (starts before grip loss),
shifts, turbo, wind, suspension, gravel. Speed feel: 60 exciting,
80 intense, 100 dangerous, 120+ extremely demanding on backroads.

## Acceptance tests (summary)
01 throttle discipline uphill corner; 02 excess entry -> understeer wide;
03 lift-off rotation; 04 15-25 deg slide recovery; 05 linked corners
weight transfer; 06 crest unloading; 07 two wheels gravel asymmetric;
08 frame-rate independence within ~2%; 09 skill expression repeatable
gains; 10 30-min intrinsic enjoyment. Full text in design session;
telemetry overlay required (speed, RPM, gear, inputs, sideslip, yaw,
g, per-wheel slip/load/compression/utilization, surface, timesteps).
Parameters exposed in config/inspector, tunable without rewriting sim.

## Measurements (handling ease)
Same Godot 4.5.1 builds at 120 Hz physics, comparing main at `2306f6d`
with `game/handling-ease`. The dry slalom has eight gates 27 m apart.
The lateral-grip sweep measures acceleration perpendicular to travel and
accepts samples within 1 m/s of each target speed.

| Measurement | Main | Handling ease |
| --- | ---: | ---: |
| Slalom, first to last | 8.542 s | 8.542 s |
| Slalom, gates missed | 0 of 8 | 0 of 8 |
| Slalom, worst gate error | 1.234 m | 1.229 m |
| Peak lateral grip at 15 m/s target | 0.974 g | 0.975 g |
| Peak lateral grip at 25 m/s target | 1.021 g | 1.027 g |
| Peak lateral grip at 35 m/s target | 1.033 g | 1.073 g |

The slalom held its baseline time. High-speed grip rose by 0.040 g at the
35 m/s target and stayed within the 0.95–1.10 g handling band.

| Entry sideslip | Prompt catches per direction | Main settle | Handling ease settle | Main / handling road use |
| --- | ---: | ---: | ---: | ---: |
| 8° | 5/5 | 0.192 s | 0.192 s | 0.423 / 0.428 m |
| 15° | 5/5 | 0.292 s | 0.292 s | 1.199 / 1.199 m |
| 25° | 5/5 | 0.458 s | 0.458 s | 2.783 / 2.766 m |
| 35° | 5/5 | 0.608 s | 0.608 s | 4.324 / 4.329 m |
| 45° | 5/5 | 0.875 s | 0.867 s | 6.381 / 6.400 m |

The 0.30 s delay still missed all five attempts per direction at 45°.
At McEwen the cautious, smooth and early-power exits reached 24.562,
26.000 and 27.944 m/s. Early power spent 29 ticks on the shoulder. The
0.725 s lift restored a paved line at 24.790 m/s.

## Priorities
P0 chassis/contact, suspension/load, nonlinear tires/combined slip,
steering, engine/throttle, braking, AWD, over/understeer, reset.
P1 diffs, transmission/boost, camera, audio, surfaces, telemetry.
P2 vibration, assists, airborne. Scope: one car, one road, third-person,
controller+keyboard, essential audio, instant restart. Deferred:
multiplayer, traffic, police, story, economy, damage, weather, day/night.

## Open conflicts to resolve
- RESOLVED Dec 29, 2026: California Gold is the prototype default;
  Last Light (B3 dusk) is the showcase preset.
- Full verbatim spec (21 sections) lives in James's ChatGPT session;
  this file is the implementation-facing condensation. Replace with
  verbatim if James exports it.
