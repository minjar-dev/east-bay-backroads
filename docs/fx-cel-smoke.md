# 3D cel tire smoke

Replace the smoke sprite with a shared low-poly cluster of overlapping
icospheres. Use white, lilac and lavender lighting bands and an inverted ink
hull with the coupe outline color and a 4 px target. The puffs write depth,
including where they overlap each other, the car and the road.

Sample emission at the tire contact. Let each puff rise along the contact
normal and drift with the car's heading. Quantize growth and opacity over the
existing lifetime, then recycle the slot. Render a fixed pool of 64 puffs
with instancing and no shadow casting.

Keep [smoke physics](fx-smoke-physics.md) profile values, rate caps and work
inputs. Rear tires can emit from lateral or powered slip. Front smoke comes
only from powered slip on AWD, at a lower rate and size. Tread marks still
use both kinds of slip and their existing contact paths.

## Acceptance

- Reuse the matched 120 Hz fixture. RWD front emissions are zero, a powered
  AWD front can emit, and a heavily loaded front tire cornering without
  powered slip still lays tread without smoke.
- Muscle emits at least twice the roadster's count and integrated
  opacity-weighted projected area. Mass, power, tread speed and work still
  increase count and birth width independently.
- Hold one rear puff after birth. It moves up and away from contact, grows
  and fades in discrete steps, and leaves the pool's live set by 0.55 s.
  A saturated AWD run stays within the fixed pool and clears on reset.
- Capture matched rear-drive launches on Carquinez with the muscle and
  roadster smoke profiles. Check the three-tone clouds, ink and tire marks
  in the rendered frames. Target 16.67 ms P95 at 1280×720 with VSync off
  during both continuous replay and active smoke and marks.

## Verification

### Matched 120 Hz contact fixture

| Smoke profile | Emitted puffs | Birth width (m) | Integrated coverage (m²·s) | Peak live |
| --- | ---: | ---: | ---: | ---: |
| Light roadster | 28 | 0.333 | 1.664 | 12 |
| Current coupe | 34 | 0.373 | 2.919 | 16 |
| Supercharged muscle | 102 | 0.650 | 45.348 | 46 |

Coverage uses the sum of live nominal width squared times opacity over one
second. Muscle emitted 3.64× as many puffs and produced 27.3× the coverage of
the roadster. All three RWD fixtures emitted zero front puffs. The saturated
AWD fixture emitted 80 puffs per front tire and 122 per rear tire, recycling
at 64 live slots. Each cluster has 320 triangles. Growth, fade, expiry, reset,
and independent increases in mass, power, tread speed and slip work passed.

### Carquinez burnout

| Supercharged muscle profile | Light roadster profile |
| --- | --- |
| ![White and lavender inked billows behind the coupe](art/shots/carquinez/cel-smoke-supercharged-muscle.png) | ![Small outlined wisps at the rear contact](art/shots/carquinez/cel-smoke-light-roadster.png) |
| 44 live puffs, 66 rear emissions | 5 live puffs, 27 rear emissions |

Both frames use the same RWD coupe chassis and the same actual tire inputs
at 0.917 s and 2.656 m/s. Each had four live tread marks and zero front
emissions. The tighter growth curve keeps the front of the coupe in view
while the muscle profile fills the area around the rear tires.

The offline road rebuild matched the imported mesh buffer byte for byte.
It used 462 points over 7.322 km, with centerline elevations from 23.0 to
201.6 m, and produced 924 vertices and 922 triangles. Route data © OpenStreetMap
contributors.

All 122 Python tests and 26 headless Godot runs passed. The arcade replay
finished 462 points at tick 52,228 with 2.236 m peak lateral error. The McEwen
exits passed at 30, 60 and 120 FPS.

### Frame timing

Godot 4.5.1 Compatibility on NVIDIA T500 driver 621.47 at 1280×720,
VSync disabled. The muscle launch replay ran through the regular chase view.
Each run discarded 45 warmup frames and measured 600 continuous frames and
600 frames with both smoke and marks active.

| Run | Continuous median | Continuous P95 | Active median | Active P95 |
| --- | ---: | ---: | ---: | ---: |
| 1, 0% GPU preflight | 4.73 ms | 7.16 ms | 4.95 ms | 7.48 ms |
| 2, immediate repeat | 4.78 ms | 7.14 ms | 5.00 ms | 7.18 ms |
| 3, 0% GPU preflight | 4.94 ms | 6.39 ms | 5.20 ms | 6.52 ms |

Worst P95 was 7.48 ms against the 16.67 ms budget. The sandbox prevented
Godot from saving its shader cache to disk. Run 1 logged an ObjectDB warning
after printing the results, as seen in some earlier smoke captures.

~~~powershell
godot --headless --path game --fixed-fps 120 --script tests/test_smoke_physics.gd
godot --path game --fixed-fps 120 --disable-vsync --resolution 1280x720 --script tests/capture_burnout.gd -- --smoke-profile=supercharged-muscle
godot --path game --fixed-fps 120 --disable-vsync --resolution 1280x720 --script tests/capture_burnout.gd -- --smoke-profile=light-roadster
godot --path game --disable-vsync --resolution 1280x720 --script tests/capture_burnout.gd -- --smoke-profile=supercharged-muscle --profile
~~~
