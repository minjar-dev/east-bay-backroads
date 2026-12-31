# GT Coupe — fictional archetype spec

**Branch:** `docs/car-specs-fix` · **Status:** research / spec only · **Not in game**
**Inspiration:** Nissan Skyline GT-R R33 (1993–1998) / R34 (1999–2002), RB26DETT 2.6 L twin-turbo inline-6, AWD

> All real-vehicle figures below are sourced from published manufacturer/press specifications and secondary automotive references. This document is a design input only: no badges, names, or likenesses of real cars appear in the game. Values are starting points for tuning, not final numbers.

## Sourced real stats — Nissan Skyline GT-R R33 / R34

| Parameter | R33 GT-R (~1993–1998) | R34 GT-R (~1999–2002) | Source |
|---|---|---|---|
| Curb weight | ~1,540 kg (~3,395 lb) | ~1,540–1,610 kg (~3,395–3,550 lb) | Nissan factory specs; Edmunds used-car specs |
| Power | 276 hp (JDM agreed) @ 6,800 rpm | 276 hp (JDM agreed) @ 6,800 rpm | Nissan press specs; Car & Driver road tests |
| Torque | ~289 lb-ft (~392 Nm) @ 4,400 rpm | ~289 lb-ft (~392 Nm) @ 4,400 rpm | Nissan press specs; Car & Driver road tests |
| Drivetrain | AWD, ATTESA E-TS Pro, 5-speed manual | AWD, ATTESA E-TS Pro, 6-speed manual | Nissan factory specs |
| Final drive | ~4.11 | ~4.11 | Nissan factory specs |
| Weight distribution | ~54 / 46 (F/R) | ~54 / 46 (F/R) | Nissan / press measurements |
| Wheelbase | 105.7 in (2,685 mm) | 106.9 in (2,715 mm) | Nissan factory specs |
| Track (F/R) | ~58.7 / 59.1 in (1,490 / 1,500 mm) | ~58.7 / 59.1 in (1,490 / 1,500 mm) | Nissan factory specs |
| Tire size | 225/50R16 | 245/45R17 (255/40ZR17 rear V-Spec) | Nissan factory specs; tire sidewall data |
| Tire radius (loaded) | ~0.32 m | ~0.33 m | Derived from tire size |
| 0–60 mph | ~5.0–5.3 s | ~4.8–5.1 s | Car & Driver / Road & Track road tests |
| 60–0 braking | ~35–38 m (~115–125 ft) | ~34–37 m (~112–121 ft) | Car & Driver / Road & Track road tests |
| Lateral grip (skidpad) | ~0.88–0.93 g | ~0.90–0.95 g | Car & Driver / Road & Track road tests |
| Dimensions (L × W × H) | 178.0 × 71.9 × 52.8 in | 180.7 × 72.4 × 53.1 in | Nissan factory specs |

**Sources cited:** Nissan Skyline GT-R factory specifications (press kit / owner's manual data), Edmunds used-car specification pages, Car and Driver and Road & Track road-test data (1993–2002 model years), tire sidewall size data. No single source provided every figure; where ranges are shown they reflect year/market variation across these sources.

## Translation to handling-spec parameters

Mapped to `docs/handling-spec.md` conventions (v0.1, filed Dec 29 2026) as starting values for a fictional gt-coupe archetype. Units in SI per spec.

| Handling-spec parameter | Value | Basis |
|---|---|---|
| Mass | 1,575 kg | R33/R34 midpoint (~1,540–1,610 kg), rounded |
| Engine | 2.6 L inline-6, twin-turbo | RB26DETT |
| Power | 276 hp (~206 kW) @ 6,800 rpm | JDM-agreed GT-R output |
| Torque | 289 lb-ft (~392 Nm) @ 4,400 rpm | RB26DETT |
| Drivetrain | AWD, center diff bias rear | ATTESA E-TS Pro |
| Weight distribution | 54 / 46 (F/R) | Sourced |
| Wheelbase | 2.70 m | ~2,700 mm midpoint |
| Track | 1.49 m (F) / 1.50 m (R) | Sourced |
| CoM height | ~0.51 m | Low two-door coupe, estimate |
| Tire radius | 0.32 m | 225/50R16 loaded radius |
| 0–60 mph target | 5.0–5.3 s | Sourced road tests |
| 60–0 braking target | ~35–38 m (~115–125 ft) | Sourced road tests |
| Lateral grip target | ~0.90–0.94 g dry | Sourced skidpad |
| Suspension frequency | ~2.1–2.4 Hz | Firm GT-R suspension |
| Roll angle @ 1 g | ~3–5 deg | Stiff suspension, low body |

**Translation notes:**
- vs the coupe benchmark (1,325 kg turbo AWD coupe, 57/43 weight, 2.52 m wheelbase): the GT-R is ~250 kg heavier, slightly more front-biased (54/46 vs 57/43), longer wheelbase (2.70 m vs 2.52 m), and also AWD — strong launch traction and power out of corners, more understeer on entry than a balanced RWD car, more momentum, slower direction changes.
- AWD with rear-biased center diff: launch hooks up hard, sustained rear slip possible if center diff is locked; power oversteer tunable via diff bias.
- Tire radius 0.32 m vs coupe 0.315 m; wider low-profile rubber (245/45R17 optional) — grip target near the sport sedan's ceiling.
- Grip target (~0.90–0.94 g) above the benchmark's 0.95–1.10 g range bottom end; AWD helps put power down but adds mass.

## Burnout / launch character

From `docs/m3-burnout.md` (Dec 31): dry standing starts, longitudinal slip, screech/smoke/marks from powered tires.

- **AWD + ~289 lb-ft:** both axles powered, so standing-start wheelspin is split front/rear; rear slip alone won't dominate as on a RWD car. AWD hooks up hard on dry pavement but can light up both ends on loose or damp surfaces.
- **Launch traction loss:** controllable but prolonged if center diff is locked — high sustained slip possible with AWD torque split, unlike the brief 1–2 second bark of the light roadster. Throttle modulation keeps the launch clean (per m3-burnout.md: peak rear slip fell from 3.04 at full trigger to 0.465 with modulation).
- **Momentum:** ~1,575 kg carries strong momentum through corners but changes direction slowly; AWD pulls the car out of corners aggressively once steering is straight.
- **Braking:** heavier car, longer stopping distance than the coupe's 34–38 m target; brake bias forward aids stability under braking.

## Interior notes for first-person cam

Roadmap (`docs/roadmap.md`, "Interiors + first-person camera") flags future car models with interior (dash, wheel, seats) for first-person cam. GT-coupe interior character:

- **Seating position:** sporty but upright, hip point ~0.44 m above seat — GT touring posture, lower than a sedan but not as low as a pure roadster.
- **Steering wheel:** medium diameter (~15 in), thick rim, airbag — GT-oriented, less quick than the roadster's small wheel.
- **Dash:** gauge cluster with central tach, boost gauge prominent (twin-turbo), practical ergonomics, more switches than a lightweight sports car.
- **Pedals:** street-spaced, not heel-toe optimized; shifter (5/6-speed) with mechanical throw between seats.
- **Visibility:** 2+2 layout with rear seats, long hood; forward visibility decent over the nose but A-pillars and wide body reduce edge-reading precision on narrow roads.
- **Footwell:** wide, transmission tunnel between seats but less intrusive than mid-engine; driver centered in LHD.
- **First-person feel:** refined, technological, "GT cockpit" — more insulation and structure between driver and outside; suits a road where pace and comfort matter as much as placement.

## Open questions

- None blocking this spec. Values to be validated against `handling-spec.md` acceptance tests when the archetype is prototyped.
