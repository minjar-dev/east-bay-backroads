# Sport Sedan — fictional archetype spec

**Branch:** `docs/car-specs-2` · **Status:** research / spec only · **Not in game**
**Inspiration:** BMW E39 M5 (1998–2003), 4.9 L V8, RWD high-performance sedan

> All real-vehicle figures below are sourced from published manufacturer/press specifications and secondary automotive references. This document is a design input only: no badges, names, or likenesses of real cars appear in the game. Values are starting points for tuning, not final numbers.

## Sourced real stats — BMW E39 M5

| Parameter | E39 M5 (~1998–2003) | Source |
|---|---|---|
| Curb weight | ~1,835–1,865 kg (~4,045–4,110 lb) | BMW factory specs; Edmunds used-car specs |
| Power | ~394 hp @ 6,600 rpm | BMW press specs; Car & Driver road tests |
| Torque | ~369 lb-ft (~500 Nm) @ 3,800 rpm | BMW press specs; Car & Driver road tests |
| Drivetrain | RWD, 6-speed manual / SMG automated manual | BMW factory specs |
| Weight distribution | ~51 / 49 (F/R) | BMW / press measurements |
| Wheelbase | 2,865 mm (112.8 in) | BMW factory specs |
| Track (F/R) | ~1,490 / 1,525 mm | BMW factory specs |
| Tire size | 245/40ZR18 / 275/35ZR18 | BMW factory specs; tire sidewall data |
| Tire radius (loaded) | ~0.33 m (F) / ~0.32 m (R) | Derived from tire size |
| 0–60 mph | ~4.8–5.2 s | Car & Driver / Road & Track road tests |
| 60–0 braking | ~32–36 m (~105–120 ft) | Car & Driver / Road & Track road tests |
| Lateral grip (skidpad) | ~0.88–0.93 g | Car & Driver / Road & Track road tests |
| Dimensions (L × W × H) | ~4,725 × 1,820 × 1,440 mm | BMW factory specs |

**Sources cited:** BMW E39 M5 factory specifications (press kit / owner's manual data), Edmunds used-car specification pages, Car and Driver and Road & Track road-test data (1998–2003 model years), tire sidewall size data. No single source provided every figure; where ranges are shown they reflect year/market variation across these sources.

## Translation to handling-spec parameters

Mapped to `docs/handling-spec.md` conventions (v0.1, filed Dec 29 2026) as starting values for a fictional sport-sedan archetype. Units in SI per spec.

| Handling-spec parameter | Value | Basis |
|---|---|---|
| Mass | 1,850 kg | E39 M5 midpoint (~1,835–1,865 kg), rounded |
| Engine | 4.9 L V8, naturally aspirated | E39 M5 S62 |
| Power | 394 hp (~294 kW) @ 6,600 rpm | E39 M5 |
| Torque | 369 lb-ft (~500 Nm) @ 3,800 rpm | E39 M5 |
| Drivetrain | RWD, open diff | E39 M5 |
| Weight distribution | 51 / 49 (F/R) | Sourced |
| Wheelbase | 2.87 m | 2,865 mm |
| Track | 1.49 m (F) / 1.53 m (R) | Sourced |
| CoM height | ~0.53 m | Large sedan body, estimate |
| Tire radius | 0.33 m | 245/40ZR18 loaded radius |
| 0–60 mph target | 4.8–5.2 s | Sourced road tests |
| 60–0 braking target | ~34–38 m (~112–125 ft) | Sourced road tests |
| Lateral grip target | ~0.90–0.93 g dry | Sourced skidpad |
| Suspension frequency | ~2.1–2.4 Hz | Firm sport-sedan suspension |
| Roll angle @ 1 g | ~3–5 deg | Stiff suspension, tall/heavy body |

**Translation notes:**
- vs the coupe benchmark (1,325 kg turbo AWD coupe, 57/43 weight, 2.52 m wheelbase): the sport sedan is ~525 kg heavier, almost perfectly balanced (51/49 vs 57/43), much longer wheelbase (2.87 m vs 2.52 m), RWD vs AWD — neutral cornering balance but slow direction changes, strong V8 thrust out of corners, less launch traction than AWD, more understeer on entry due to mass and length.
- High mass and long wheelbase = strong momentum, committed cornering, less tossable than lighter cars; high power-to-weight still gives strong straight-line performance.
- Staggered tires (245 front / 275 rear) — wide rear rubber aids traction but encourages power oversteer under throttle.
- Long wheelbase increases pitch under braking/acceleration; high CoM for a sports car means more roll than the benchmark.

## Burnout / launch character

From `docs/m3-burnout.md` (Dec 31): dry standing starts, longitudinal slip, screech/smoke/marks from powered tires.

- **RWD + ~369 lb-ft V8 torque:** rear-wheel burnout very easy to induce; high torque at low RPM means rear slip climbs fast at launch and can be sustained with throttle.
- **Launch traction loss:** pronounced but controllable; RWD puts all ~500 Nm at the rear, so full-throttle launches produce a longer, smokier rear burnout than lighter RWD cars. Throttle modulation keeps it clean (per m3-burnout.md: peak rear slip fell from 3.04 at full trigger to 0.465 with modulation).
- **Momentum:** ~1,850 kg carries enormous speed through corners; slowest direction changes of any archetype here; once committed to a line, the car resists correction.
- **Braking:** heavy car but large brakes; target ~34–38 m (close to the coupe benchmark despite far more mass); significant brake dive given weight and height.

## Interior notes for first-person cam

Roadmap (`docs/roadmap.md`, "Interiors + first-person camera") flags future car models with interior (dash, wheel, seats) for first-person cam. Sport-sedan interior character:

- **Seating position:** upright, commanding, hip point ~0.48 m above seat — executive sedan posture, high visibility but less low-slung sports-car connection.
- **Steering wheel:** medium diameter (~15 in), thick rim, airbag, multi-function controls — touring-oriented, less quick than the roadster's small wheel.
- **Dash:** driver-focused analog cluster (tach center), center console with climate/audio/navigation controls, quality materials, more switches and screens than a lightweight sports car.
- **Pedals:** street-spaced, not heel-toe optimized; shifter (6-speed manual or SMG) with moderate throw between seats.
- **Visibility:** large sedan glass area but tall hood and thick A-pillars; forward edge-reading precision lower than a low sports car.
- **Footwell:** wide, transmission tunnel present but not intrusive; driver centered in LHD.
- **First-person feel:** refined, insulated, "executive cockpit" — substantial structure between driver and outside; suits a road where pace and comfort matter, less where precision placement does.

## Open questions

- None blocking this spec. Values to be validated against `handling-spec.md` acceptance tests when the archetype is prototyped.
