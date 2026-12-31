# Smoke and tire sound under slip

Scale each pavement contact by estimated slip work rate, using tire force
and tread or lateral slip speed. Powered overspeed works from a standing
start. An undriven axle contributes only a small fraction of lateral smoke
and cannot emit powered smoke. Preserve the stock AWD and rear-drive handling
fixtures and the per-contact origin. Thin wisps should develop into larger,
denser white billows. Marks start faint, darken with work, and fade with age.
Screech follows the contact severity, with a separate scrub cue near peak grip.

Verify actual rear-drive standing launch emissions at the front and rear,
near-zero smoke on a near-limit run, and the growth of puff size, opacity,
emission rate, track opacity and screech. Capture both cases, profile the
on-screen effects at 1280×720 against 16.67 ms P95 and run the full test suites.

## Verification

The standing launch used the existing coupe fixture configured for rear drive
with zero front torque. It emitted **0 front / 112 rear puffs** over the
15 m run. The [real-route burnout frame](art/shots/carquinez/smoke-scale-rwd.png)
shows 9 live puffs and 4 tread marks at 0.917 s and 2.66 m/s. Cumulative
emissions at the frame were 0/0/16/15 in FL/FR/RL/RR order. The rear slip ratios
were 6.07 and 6.65, and the normalized screech level reached 1.00.

The [gentle McEwen exit](art/shots/carquinez/smoke-scale-limit.jpg) was captured
as the first tire crossed 95% utilization. The replay peaked at 100% tire
utilization with only two visible puffs at any instant. The smooth exit reached
25.997 m/s with zero shoulder ticks. The scripted smoke ramp also checks
puff size, opacity, frequency, tread-mark opacity and screech.

The quiet NVIDIA T500 run used 1280×720 Compatibility, VSync off, 45 warmup
frames and 600 frames per sample. GPU utilization at preflight was 0%.

| Sample | Median | P95 |
| --- | ---: | ---: |
| Continuous rear-drive replay | 4.31 ms | 5.94 ms |
| Live smoke and marks | 4.61 ms | 6.20 ms |

Worst P95 was 6.20 ms against the 16.67 ms budget. Screech follows the
strongest paved contact and was checked through its amplitude envelope.
Listening in a controller playtest remains open.

The offline route rebuild used 462 points over 7.322 km
(© OpenStreetMap contributors). The terrain ranged from −38.0 to 273.9 m
and had 353,082 vertices and 703,752 triangles. The generated asphalt and
terrain buffers matched the capture fixture byte for byte.

```powershell
godot --path game --fixed-fps 120 --disable-vsync --resolution 1280x720 --script tests/capture_burnout.gd -- --rwd
godot --path game --fixed-fps 120 --disable-vsync --resolution 1280x720 --script tests/test_three_exit.gd -- --capture --smoke-scale
godot --path game --disable-vsync --resolution 1280x720 --script tests/capture_burnout.gd -- --rwd --profile
```

All 122 offline Python tests and 25 headless Godot runs passed. The
three-exit regressions passed at 30, 60 and 120 FPS, and the full 462-point
arcade replay matched the prior driving trace at tick 52,228. Several
headless runs emitted the existing Godot audio shutdown warning.
