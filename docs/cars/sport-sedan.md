# Sport Sedan — fictional archetype spec

**Branch:** `docs/car-specs-fix` · **Status:** research / spec only · **Not in game**
**Inspiration:** BMW M3 modern (F80 / G80, ~2014–2024), S55 / S58 3.0 L twin-turbo inline-6, RWD

> All real-vehicle figures below are sourced from published manufacturer/press specifications and secondary automotive references. This document is a design input only: no badges, names, or likenesses of real cars appear in the game. Values are starting points for tuning, not final numbers.

## Sourced real stats — BMW M3 modern (F80 / G80)

| Parameter | F80 M3 (~2014–2018) | G80 M3 (~2021–2024) | Source |
|---|---|---|---|
| Curb weight | ~1,615–1,695 kg (~3,560–3,735 lb) | ~1,725–1,815 kg (~3,800–4,000 lb) | BMW factory specs; Edmunds used-car specs |
| Power | 425 hp @ 5,500–7,000 rpm | 473 hp @ 6,250 rpm (Competition 503 hp) | BMW press specs; Car & Driver road tests |
| Torque | 406 lb-ft (~550 Nm) @ 1,350–5,500 rpm | 406 lb-ft (~550 Nm) @ 2,600–5,500 rpm | BMW press specs; Car & Driver road tests |
| Drivetrain | RWD, 6-speed manual / 7-speed M-DCT | RWD / xDrive AWD, 8-speed M Steptronic | BMW factory specs |
| Weight distribution | ~51 / 49 (F/R) | ~51 / 49 (F/R) | BMW / press measurements |
| Wheelbase | 112.2 in (2,851 mm) | 112.2 in (2,851 mm) | BMW factory specs |
| Track (F/R) | ~59.1 / 60.0 in (1,500 / 1,525 mm) | ~59.4 / 60.6 in (1,510 / 1,540 mm) | BMW factory specs |
| Tire size | 275/35ZR19 / 285/30ZR20 | 275/35ZR19 / 285/30ZR20 | BMW factory specs; tire sidewall data |
| Tire radius (loaded) | ~0.33 m (F) / ~0.32 m (R) | ~0.33 m (F) / ~0.32 m (R) | Derived from tire size |
| 0–60 mph | ~3.9–4.1 s | ~3.8–4.0 s (Competition) | Car & Driver / Road & Track road tests |
| 60–0 braking | ~32–36 m (~105–120 ft) | ~31–35 m (~102–115 ft) | Car & Driver / Road & Track road tests |
| Lateral grip (skidpad) | ~0.93–0.98 g | ~0.95–1.00 g | Car & Driver / Road & Track road tests |
| Dimensions (L × W × H) | 179.5 × 73.5 × 56.1 in | 185.2 × 75.2 × 55.0 in | BMW factory specs |

**Sources cited:** BMW M3 factory specifications (press kit / owner's manual data), Edmunds used-car specification pages, Car and Driver and Road & Track road-test data (2014–2024 model years), tire sidewall size data. No single source provided every figure; where ranges are shown they reflect year/market variation across these sources.

## Translation to handling-spec parameters

Mapped to `docs/handling-spec.md` conventions (v0.1, filed Dec 29 2026) as starting values for a fictional sport-sedan archetype. Units in SI per spec.

| Handling-spec parameter | Value | Basis |
|---|---|---|
| Mass | 1,725 kg | G80 midpoint (~1,725–1,815 kg), rounded |
| Engine | 3.0 L inline-6, twin-turbo | S58 |
| Power | 473 hp (~353 kW) @ 6,250 rpm | G80 M3 |
| Torque | 406 lb-ft (~550 Nm) @ 2,600–5,500 rpm | G80 M3 |
| Drivetrain | RWD, open diff | M3 RWD |
| Weight distribution | 51 / 49 (F/R) | Sourced |
| Wheelbase | 2.85 m | 2,851 mm |
| Track | 1.51 m (F) / 1.54 m (R) | Sourced |
| CoM height | ~0.54 m | Large sedan body, estimate |
| Tire radius | 0.33 m | 275/35ZR19 loaded radius |
| 0–60 mph target | 3.8–4.0 s | Sourced road tests |
| 60–0 braking target | ~34–38 m (~112–125 ft) | Sourced road tests |
| Lateral grip target | ~0.94–0.98 g dry | Sourced skidpad |
| Suspension frequency | ~2.2–2.6 Hz | Firm sport-sedan suspension |
| Roll angle @ 1 g | ~3–5 deg | Stiff suspension, tall/heavy body |

**Translation notes:**
- vs the coupe benchmark (1,325 kg turbo AWD coupe, 57/43 weight, 2.52 m wheelbase): the modern M3 is ~400 kg heavier, almost perfectly balanced (51/49 vs 57/43), much longer wheelbase (2.85 m vs 2.52 m), RWD vs AWD — neutral cornering balance but slow direction changes, strong twin-turbo thrust out of corners, less launch traction than AWD, more understeer on entry due to mass and length.
- High mass and long wheelbase = strong momentum, committed cornering, less tossable than lighter cars; once committed to a line, the car resists correction.
- Staggered tires (275 front / 285 rear) — wide rear rubber aids traction but encourages power oversteer under throttle.
- Long wheelbase increases pitch under braking/acceleration; high CoM for a sports car means more roll than the benchmark.

## Burnout / launch character

From `docs/m3-burnout.md` (Dec 31): dry standing starts, longitudinal slip, screech/smoke/marks from powered tires.

- **RWD + ~406 lb-ft twin-turbo torque:** rear-wheel burnout easy to induce; broad turbo torque means rear slip climbs fast at launch and can be sustained with throttle.
- **Launch traction loss:** pronounced but controllable; RWD puts all ~550 Nm at the rear, so full-throttle launches produce a longer, smokier rear burnout than lighter RWD cars. Throttle modulation keeps it clean (per m3-burnout.md: peak rear slip fell from 3.04 at full trigger to 0.465 with modulation).
- **Momentum:** ~1,725 kg carries enormous speed through corners; slowest direction changes of any archetype here; once committed to a line, the car resists correction.
- **Braking:** heavy car but large brakes; target ~34–38 m (close to the coupe benchmark despite far more mass); significant brake dive given weight and height.

## Interior notes for first-person cam

Roadmap (`docs/roadmap.md`, "Interiors + first-person camera") flags future car models with interior (dash, wheel, seats) for first-person cam. Sport-sedan interior character:

- **Seating position:** upright, commanding, hip point ~0.48 m above seat — executive sedan posture, high visibility but less low-slung sports-car connection.
- **Steering wheel:** medium diameter (~15 in), thick rim, airbag, multi-function controls — touring-oriented, less quick than the roadster's small wheel.
- **Dash:** driver-focused analog/digital cluster (tach center), center console with climate/audio/navigation controls, quality materials, more switches and screens than a lightweight sports car.
- **Pedals:** street-spaced, not heel-toe optimized; shifter (6-speed manual or M-DCT) with moderate throw between seats.
- **Visibility:** large sedan glass area but tall hood and thick A-pillars; forward edge-reading precision lower than a low sports car.
- **Footwell:** wide, transmission tunnel present but not intrusive; driver centered in LHD.
- **First-person feel:** refined, insulated, "executive cockpit" — substantial structure between driver and outside; suits a road where pace and comfort matter, less where precision placement does.

## Open questions

- None blocking this spec. Values to be validated against `handling-spec.md` acceptance tests when the archetype is prototyped.
