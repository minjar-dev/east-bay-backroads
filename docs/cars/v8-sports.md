# V8 Sports — fictional archetype spec

**Branch:** `docs/car-specs-2` · **Status:** research / spec only · **Not in game**
**Inspiration:** Chevrolet Corvette C5 (1997–2004), 5.7 L LS1 V8, RWD mid-engine-ish front-mid sports car

> All real-vehicle figures below are sourced from published manufacturer/press specifications and secondary automotive references. This document is a design input only: no badges, names, or likenesses of real cars appear in the game. Values are starting points for tuning, not final numbers.

## Sourced real stats — Chevrolet Corvette C5

| Parameter | C5 (~1997–2004) | Source |
|---|---|---|
| Curb weight | ~1,465–1,510 kg (~3,230–3,330 lb) | GM factory specs; Edmunds used-car specs |
| Power | ~345–350 hp @ 5,200–5,600 rpm | GM press specs; Car & Driver road tests |
| Torque | ~350–375 lb-ft (~475–508 Nm) @ 4,000 rpm | GM press specs; Car & Driver road tests |
| Drivetrain | RWD, 6-speed manual / 4-speed automatic | GM factory specs |
| Weight distribution | ~49 / 51 (F/R) | GM / press measurements |
| Wheelbase | 2,667 mm (105.0 in) | GM factory specs |
| Track (F/R) | ~1,495 / 1,530 mm | GM factory specs |
| Tire size | 245/45ZR17 / 275/40ZR17 | GM factory specs; tire sidewall data |
| Tire radius (loaded) | ~0.33 m (F) / ~0.32 m (R) | Derived from tire size |
| 0–60 mph | ~4.8–5.2 s | Car & Driver / Road & Track road tests |
| 60–0 braking | ~32–36 m (~105–120 ft) | Car & Driver / Road & Track road tests |
| Lateral grip (skidpad) | ~0.88–0.93 g | Car & Driver / Road & Track road tests |
| Dimensions (L × W × H) | ~4,485 × 1,845 × 1,220 mm | GM factory specs |

**Sources cited:** Chevrolet Corvette C5 factory specifications (press kit / owner's manual data), Edmunds used-car specification pages, Car and Driver and Road & Track road-test data (1997–2004 model years), tire sidewall size data. No single source provided every figure; where ranges are shown they reflect year/market variation across these sources.

## Translation to handling-spec parameters

Mapped to `docs/handling-spec.md` conventions (v0.1, filed Dec 29 2026) as starting values for a fictional V8-sports archetype. Units in SI per spec.

| Handling-spec parameter | Value | Basis |
|---|---|---|
| Mass | 1,475 kg | C5 midpoint (~1,465–1,510 kg), rounded |
| Engine | 5.7 L V8, naturally aspirated | C5 LS1 |
| Power | 345 hp (~257 kW) @ 5,200–5,600 rpm | C5 LS1 |
| Torque | 350 lb-ft (~475 Nm) @ 4,000 rpm | C5 LS1 |
| Drivetrain | RWD, open diff | C5 |
| Weight distribution | 49 / 51 (F/R) | Sourced |
| Wheelbase | 2.67 m | 2,667 mm |
| Track | 1.50 m (F) / 1.53 m (R) | Sourced |
| CoM height | ~0.49 m | Low two-door sports car, estimate |
| Tire radius | 0.33 m | 245/45ZR17 loaded radius |
| 0–60 mph target | 4.8–5.2 s | Sourced road tests |
| 60–0 braking target | ~34–38 m (~112–125 ft) | Sourced road tests |
| Lateral grip target | ~0.90–0.93 g dry | Sourced skidpad |
| Suspension frequency | ~2.0–2.3 Hz | Firm sports-car suspension |
| Roll angle @ 1 g | ~3–5 deg | Stiff suspension, low body |

**Translation notes:**
- vs the coupe benchmark (1,325 kg turbo AWD coupe, 57/43 weight, 2.52 m wheelbase): the V8 sports car is ~150 kg heavier, almost neutral distribution (49/51 vs 57/43), longer wheelbase (2.67 m vs 2.52 m), RWD vs AWD — neutral cornering balance with strong V8 thrust, less launch traction than AWD, more power oversteer potential than the benchmark, more momentum.
- Naturally aspirated V8 = broad, immediate torque across the range (no boost onset), strong low-end urges unlike the benchmark's turbo; throttle response instant.
- Staggered tires (245 front / 275 rear) — wide rear rubber aids traction but encourages power oversteer under throttle; grip target approaches the sport sedan's ceiling.
- Long wheelbase increases pitch under braking/acceleration; leaf-spring rear (C5) gives compliant but controlled rear behavior — less precise than independent, more compliant over bumps.

## Burnout / launch character

From `docs/m3-burnout.md` (Dec 31): dry standing starts, longitudinal slip, screech/smoke/marks from powered tires.

- **RWD + ~350 lb-ft V8 torque at low RPM:** rear-wheel burnout very easy to induce; low-end torque means rear slip climbs fast at launch and can be held with throttle.
- **Launch traction loss:** pronounced but controllable; RWD puts all ~475 Nm at the rear, so full-throttle launches produce a longer, smokier rear burnout than lighter RWD cars. Throttle modulation keeps it clean (per m3-burnout.md: peak rear slip fell from 3.04 at full trigger to 0.465 with modulation).
- **Momentum:** ~1,475 kg carries strong speed through corners; committed cornering, less tossable than lighter cars, strong torque out of corners once straight.
- **Braking:** light-for-a-V8 but large brakes; target ~34–38 m (close to the coupe benchmark); brake dive moderate given low CoM.

## Interior notes for first-person cam

Roadmap (`docs/roadmap.md`, "Interiors + first-person camera") flags future car models with interior (dash, wheel, seats) for first-person cam. V8-sports interior character:

- **Seating position:** low, slightly reclined, hip point ~0.40 m above seat — sports-car posture, low to the floor, legs extended.
- **Steering wheel:** medium-small diameter (~14–15 in), thick rim, airbag — communicative but touring-tinged.
- **Dash:** driver-focused analog cluster (tach center), center console with gauges and switches, minimalist C5 cockpit, less technology than a sport sedan.
- **Pedals:** street-spaced, heel-toe feasible; shifter (6-speed) with short, mechanical throw between seats.
- **Visibility:** excellent forward visibility over a low, short hood (front-mid engine = short nose), low beltline, large glass, minimal A-pillar intrusion — great edge-reading.
- **Footwell:** narrow, transmission tunnel between seats; driver centered in LHD.
- **First-person feel:** exposed, mechanical, "driver's cockpit" — minimal structure between driver and outside; suits a touge road where placement and edge-reading matter most.

## Open questions

- None blocking this spec. Values to be validated against `handling-spec.md` acceptance tests when the archetype is prototyped.
