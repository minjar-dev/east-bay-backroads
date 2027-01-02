# Car archetypes

East Bay Backroads opens at the car selector. Use the arrow keys, D-pad or left stick to choose a car, then confirm with Enter or A. Esc or Start opens the selector during a drive. Esc or B resumes the run from there. Selecting a different chassis restarts at the run's spawn. F6 cycles cars during a drive.

S, Space and LT apply the service brakes. Holding the brake for 0.40 s below 0.12 m/s engages reverse and the HUD shows **R**. Release the pedal to stop applying reverse torque. V and X also remain available as explicit reverse controls.

## Cars and tuning

The nine source sheets live in [docs/cars](cars/). The red GT Coupe uses the existing 1,325 kg, 360 hp, 40:60 AWD setup from the [handling spec](handling-spec.md). The separate 1,575 kg, 276 hp design-sheet values are recorded in the catalog. The existing exterior supplies the GT Coupe model. All cars have four animated wheels and a dashboard and steering-wheel stub for the driver view.

[Car catalog](../game/scripts/car_catalog.gd) holds the mass, rated power, drive split, weight balance, wheelbase, tire radius, smoke yield, grip, suspension and engine data. It also records each source sheet's skidpad target. Grip is the tire model's peak dry-asphalt friction coefficient at reference load. Downforce is the multiplier in `force = coefficient × speed × max(0, speed − 21)`, with speed in m/s and force in newtons. The car's suspension carries that load. Launch torque limits on the Sport Sedan, V8 Sports and Luxury Muscle use contact load and slip and fade with speed.

| Car | HP | Drive | kg | Grip μ | Δμ | Downforce coefficient | Δ coefficient | Downforce at 35 m/s |
| --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| GT Coupe | 360 | AWD | 1,325 | 1.10 | — | 1.10 | — | 539 N |
| Light Roadster | 115 | RWD | 1,000 | 1.13 | +0.03 | 1.20 | +0.10 | 588 N |
| Rally Sedan | 280 | AWD | 1,500 | 1.23 | +0.13 | 1.65 | +0.55 | 809 N |
| Supercharged Muscle | 355 | RWD | 1,650 | 1.14 | +0.04 | 1.25 | +0.15 | 613 N |
| Sport Sedan | 473 | RWD | 1,725 | 1.25 | +0.15 | 1.65 | +0.55 | 809 N |
| Rear-Engine Sports | 282 | RWD | 1,375 | 1.18 | +0.08 | 1.45 | +0.35 | 711 N |
| V8 Sports | 345 | RWD | 1,475 | 1.22 | +0.12 | 1.60 | +0.50 | 784 N |
| Classic Pony | 290 | RWD | 1,440 | 1.12 | +0.02 | 1.20 | +0.10 | 588 N |
| Luxury Muscle | 451 | RWD | 1,775 | 1.20 | +0.10 | 1.50 | +0.40 | 735 N |

## Captures

The lineup and selector use the same procedural models as the drive. Both lighting passes use the same camera and parked pose at Carquinez station 50. The reference sheets guided the silhouettes, paint and trim.

[Lineup](art/shots/cars/lineup.jpg) · [Car selector](art/shots/cars/car-select.jpg)

| Car | California Gold | Last Light |
| --- | --- | --- |
| GT Coupe | [Gold](art/shots/cars/gt-coupe-gold.jpg) | [Last Light](art/shots/cars/gt-coupe-last-light.jpg) |
| Light Roadster | [Gold](art/shots/cars/light-roadster-gold.jpg) | [Last Light](art/shots/cars/light-roadster-last-light.jpg) |
| Rally Sedan | [Gold](art/shots/cars/rally-sedan-gold.jpg) | [Last Light](art/shots/cars/rally-sedan-last-light.jpg) |
| Supercharged Muscle | [Gold](art/shots/cars/supercharged-muscle-gold.jpg) | [Last Light](art/shots/cars/supercharged-muscle-last-light.jpg) |
| Sport Sedan | [Gold](art/shots/cars/sport-sedan-gold.jpg) | [Last Light](art/shots/cars/sport-sedan-last-light.jpg) |
| Rear-Engine Sports | [Gold](art/shots/cars/rear-engine-sports-gold.jpg) | [Last Light](art/shots/cars/rear-engine-sports-last-light.jpg) |
| V8 Sports | [Gold](art/shots/cars/v8-sports-gold.jpg) | [Last Light](art/shots/cars/v8-sports-last-light.jpg) |
| Classic Pony | [Gold](art/shots/cars/classic-pony-gold.jpg) | [Last Light](art/shots/cars/classic-pony-last-light.jpg) |
| Luxury Muscle | [Gold](art/shots/cars/luxury-muscle-gold.jpg) | [Last Light](art/shots/cars/luxury-muscle-last-light.jpg) |

## Straight-line benchmarks

The fixture uses dry, level asphalt, a standing full-trigger start, automatic gears and 120 Hz physics. Top speed is the peak in the final 10 s of a 120 s run. The GT Coupe has a published 155–165 mph target. The other top-speed targets are provisional because the archetype sheets specify 0–60 targets only.

| Car | 0–60 target (s) | Measured 0–60 (s) | Top target (mph) | Measured top (mph) | Front / rear puffs, first 3 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| GT Coupe | 4.2–4.8 | 4.24 | 155–165 | 160.78 | 4 / 30 |
| Light Roadster | 8.0–8.5 | 8.53 | 115 | 117.04 | 0 / 0 |
| Rally Sedan | 5.0–5.5 | 4.86 | 150 | 153.78 | 38 / 26 |
| Supercharged Muscle | 6.0–6.8 | 6.90 | 140 | 144.48 | 0 / 272 |
| Sport Sedan | 3.8–4.0 | 4.83 | 165 | 168.19 | 0 / 92 |
| Rear-Engine Sports | 5.2–5.7 | 5.41 | 165 | 160.81 | 0 / 0 |
| V8 Sports | 4.8–5.2 | 5.00 | 170 | 164.91 | 0 / 72 |
| Classic Pony | 6.5–7.5 | 6.95 | 130 | 129.05 | 0 / 186 |
| Luxury Muscle | 4.3–4.6 | 5.26 | 165 | 168.11 | 0 / 122 |

The 1,000 kg roadster has the slowest standing launch. The Rally Sedan sends 48 percent of nominal drive torque forward and has the largest grip increase of the first four cars. The muscle car exceeded 8.8 peak rear slip ratio during its launch and emitted no front puffs. The Sport Sedan and Luxury Muscle have the largest 0–60 target gaps.

## Verification

Godot 4.8 on Linux ran the headless checks with the rebuilt 462-point, 7.322 km road and 353,082-vertex terrain. All 126 Python tests and 33 Godot checks passed, including simulated keyboard and controller selection, driver view, and hold-to-reverse. The full arcade replay finished at tick 52,228 with 2.2362 m peak lateral error and 0.008 mm peak wheel-contact error. Its telemetry hash was identical to main on the same engine and route. The chassis brake-to-reverse check recorded 0.0066 m/s before reverse, −2.31 m/s under the held pedal and an **R** on the HUD. Godot's headless audio driver reported generator shutdown warnings on both this branch and main.

```sh
python -m unittest discover -s tools/tests
godot --headless --path game --fixed-fps 60 --script tests/test_car_archetypes.gd
godot --headless --path game --fixed-fps 60 --script tests/test_car_select.gd
godot --headless --path game --fixed-fps 60 --script tests/test_power.gd
godot --headless --path game --fixed-fps 60 --script ../tools/tests/coupe_drive.gd
godot --path game --resolution 1280x720 --script tests/capture_car_archetypes.gd -- --profile-cars
```

The fixed Carquinez Last Light capture measured 90 frames per car after warmup at 1280×720 on Mesa llvmpipe. The software renderer exceeded the 16.67 ms budget on the baseline and both new cars. Target-GPU frame timing remains open.

| Car | Frame median | Frame P95 |
| --- | ---: | ---: |
| GT Coupe | 325.94 ms | 379.46 ms |
| Rally Sedan | 319.68 ms | 377.03 ms |
| Supercharged Muscle | 315.02 ms | 365.24 ms |
