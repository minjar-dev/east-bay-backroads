# Tire smoke by vehicle archetype

A full burnout in the current coupe should leave modest, short-lived smoke.
The light roadster should leave a smaller plume. Supercharged muscle should
produce larger, denser, overlapping billows. The style is a presentation
choice based on the burnout character in the car specs.

| Archetype | Mass (kg) | Rated power (kW) | Smoke yield |
| --- | ---: | ---: | ---: |
| [Current coupe](handling-spec.md) | 1325 | 268 | 0.13 |
| [Light roadster](cars/light-roadster.md) | 1000 | 86 | 0.84 |
| [Rally sedan](cars/rally-sedan.md) | 1500 | 209 | 0.76 |
| [GT coupe](cars/gt-coupe.md) | 1575 | 206 | 0.76 |
| [Sport sedan](cars/sport-sedan.md) | 1725 | 353 | 0.88 |
| [Rear-engine sports](cars/rear-engine-sports.md) | 1375 | 210 | 0.78 |
| [V8 sports](cars/v8-sports.md) | 1475 | 257 | 0.96 |
| [Classic pony](cars/classic-pony.md) | 1440 | 216 | 1.05 |
| [Supercharged muscle](cars/supercharged-muscle.md) | 1650 | 265 | 1.42 |
| [Luxury muscle](cars/luxury-muscle.md) | 1775 | 336 | 1.02 |

The live chassis supplies its mass. The selected archetype supplies rated
power and smoke yield. Combine yield with square-root mass and power ratios
against the current coupe. The contact supplies tread speed from wheel angular
velocity and tire radius. Powered smoke uses the longitudinal force times
tread overspeed. Lateral smoke uses the lateral force times slip speed. These
are dissipated work rates in watts, equivalent to slip energy per second.
Keep the existing paved-contact, powered-slip and drift gates. Tread speed and
contact work control emission rate and billow size. Cap the rendering pool and
the per-tire emission rate. Tread marks, screech, rumble, and driving physics
retain their existing inputs.

## Acceptance

- Replay identical two-wheel burnout input for one second at 120 Hz for the
  light roadster, default coupe, and supercharged-muscle profiles. The muscle
  fixture must emit at least twice as many puffs and twice the integrated
  visible smoke coverage of the roadster. Measure coverage as the sum of live
  billboard width squared times opacity, integrated over the replay. A muscle
  puff must also be wider at birth. The default coupe must stay below muscle
  output and width, with no more than 30 live puffs for this fixture.
- With slip held constant, raise mass, rated power, tread speed, and contact
  work individually. Each change must raise emitted count and puff width.
  Free-spinning tires off pavement or without load must stay clear.
- Capture matched road captures using the same simulated launch with different
  smoke profiles. Profile the muscle smoke at 1280×720 in Compatibility with
  VSync disabled against the 16.67 ms P95 budget. Run the offline Python and
  headless Godot suites.

## Verification

### Matched burnout fixture

One second at 120 Hz with identical rear-wheel contact inputs. Coverage is
opacity-weighted billboard area integrated over time.

| Smoke profile | Puffs emitted | Width at birth (m) | Coverage (m²·s) | Peak live puffs |
| --- | ---: | ---: | ---: | ---: |
| Light roadster | 28 | 0.333 | 3.391 | 12 |
| Current coupe | 10 | 0.187 | 0.102 | 4 |
| Supercharged muscle | 102 | 0.650 | 92.219 | 46 |

The coupe now emits roughly a quarter of its prior output (~10 vs 34 puffs), while the roadster and muscle profiles are unchanged. The muscle profile still emits 3.64× as many puffs as the roadster, with 27.2× the integrated coverage. Independently raising
mass, rated power, tread speed, or slip work increased count and birth width
in all four checks. Gravel, air and unloaded fixtures emitted zero puffs.

### Carquinez captures

Each screenshot uses the same coupe chassis set to rear drive with the
specified smoke profile. The launch frame is at 0.917 s and 2.656 m/s with
rear slip ratios of 6.07 and 6.65. Each run had four live tread marks and
zero front emissions.

| Capture | Live puffs | Rear puffs emitted |
| --- | ---: | ---: |
| [Light roadster](art/shots/carquinez/smoke-physics-light-roadster.png) | 5 | 27 |
| [Current coupe](art/shots/carquinez/smoke-physics-current-coupe.png) | 10 | 32 |
| [Supercharged muscle](art/shots/carquinez/smoke-physics-supercharged-muscle.png) | 44 | 66 |

The offline road rebuild used 462 points over 7.322 km, with centerline
elevations from 23.0 to 201.6 m. It generated 924 vertices and 922 triangles
and matched the captured road mesh buffer byte for byte. The local terrain
fixture had 353,082 vertices and 703,752 triangles, ranging from −38.0 to
273.9 m. Route data © OpenStreetMap contributors.

### Frame time

NVIDIA T500 at 1280×720 in Godot 4.5.1 Compatibility, VSync disabled. GPU
utilization was 0% before profiling. Each supercharged-muscle replay used 45
warmup frames and 600 frames per sample.

| Run | Continuous median | Continuous P95 | Active smoke median | Active smoke P95 |
| --- | ---: | ---: | ---: | ---: |
| 1 | 5.31 ms | 7.73 ms | 6.03 ms | 7.79 ms |
| 2 | 5.36 ms | 7.99 ms | 6.00 ms | 8.04 ms |

Worst P95 was 8.04 ms against the 16.67 ms budget.

```powershell
godot --headless --path game --fixed-fps 120 --script tests/test_smoke_physics.gd
godot --path game --fixed-fps 120 --disable-vsync --resolution 1280x720 --script tests/capture_burnout.gd -- --smoke-profile=supercharged-muscle
godot --path game --disable-vsync --resolution 1280x720 --script tests/capture_burnout.gd -- --smoke-profile=supercharged-muscle --profile
```

The 122 offline Python tests and 29 headless Godot runs passed. The
McEwen exits passed at 30, 60 and 120 FPS. The full arcade replay completed
462 points at tick 52,228 with 2.236 m peak lateral error. Some capture runs
reported a Godot ObjectDB warning at shutdown after saving their PNGs.
