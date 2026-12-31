# GT Coupe — fictional archetype spec

**Branch:** `docs/car-specs-2` · **Status:** research / spec only · **Not in game**
**Inspiration:** Nissan 300ZX Z32 (1990–1996), 3.0 L V6 twin-turbo 2+2 grand tourer

> All real-vehicle figures below are sourced from published manufacturer/press specifications and secondary automotive references. This document is a design input only: no badges, names, or likenesses of real cars appear in the game. Values are starting points for tuning, not final numbers.

## Sourced real stats — Nissan 300ZX Z32

| Parameter | Z32 (~1990–1996) | Source |
|---|---|---|
| Curb weight | ~1,525–1,610 kg (~3,360–3,550 lb) | Nissan factory specs; Edmunds used-car specs |
| Power | ~222–300 hp @ 6,400 rpm (twin-turbo) | Nissan press specs; Car & Driver road tests |
| Torque | ~196–283 lb-ft (~266–384 Nm) @ 3,600 rpm | Nissan press specs; Car & Driver road tests |
| Drivetrain | RWD, 5-speed manual / 4-speed automatic | Nissan factory specs |
| Weight distribution | ~53 / 47 (F/R) | Nissan / press measurements |
| Wheelbase | 2,500 mm (98.4 in) | Nissan factory specs |
| Track (F/R) | ~1,500 / 1,505 mm | Nissan factory specs |
| Tire size | 225/50R16 / 245/45R17 | Nissan factory specs; tire sidewall data |
| Tire radius (loaded) | ~0.33 m | Derived from tire size |
| 0–60 mph | ~5.5–6.2 s | Car & Driver / Road & Track road tests |
| 60–0 braking | ~37–40 m (~120–130 ft) | Car & Driver / Road & Track road tests |
| Lateral grip (skidpad) | ~0.82–0.88 g | Car & Driver / Road & Track road tests |
| Dimensions (L × W × H) | ~4,420 × 1,765 × 1,245 mm | Nissan factory specs |

**Sources cited:** Nissan 300ZX Z32 factory specifications (press kit / owner's manual data), Edmunds used-car specification pages, Car and Driver and Road & Track road-test data (1990–1996 model years), tire sidewall size data. No single source provided every figure; where ranges are shown they reflect year/market variation across these sources.

## Translation to handling-spec parameters

Mapped to `docs/handling-spec.md` conventions (v0.1, filed Dec 29 2026) as starting values for a fictional GT-coupe archetype. Units in SI per spec.

| Handling-spec parameter | Value | Basis |
|---|---|---|
| Mass | 1,550 kg | Z32 midpoint (~1,525–1,610 kg), rounded |
| Engine | 3.0 L V6, twin-turbo | Z32 VG30DETT |
| Power | 222 hp (~166 kW) @ 6,400 rpm | base twin-turbo Z32 |
| Torque | 196 lb-ft (~266 Nm) @ 3,600 rpm | base twin-turbo Z32 |
| Drivetrain | RWD, open diff | Z32 |
| Weight distribution | 53 / 47 (F/R) | Sourced |
| Wheelbase | 2.50 m | 2,500 mm |
| Track | 1.50 m (F) / 1.51 m (R) | Sourced |
| CoM height | ~0.50 m | Low two-door coupe, estimate |
| Tire radius | 0.33 m | 225/50R16 loaded radius |
| 0–60 mph target | 5.5–6.2 s | Sourced road tests |
| 60–0 braking target | ~38–41 m (~125–135 ft) | Sourced road tests |
| Lateral grip target | ~0.84–0.88 g dry | Sourced skidpad |
| Suspension frequency | ~1.8–2.1 Hz | GT coupe, firmer than roadster |
| Roll angle @ 1 g | ~4–6 deg | Firm GT suspension, long hood |

**Translation notes:**
- vs the coupe benchmark (1,325 kg turbo AWD coupe, 57/43 weight, 2.52 m wheelbase): the GT coupe is ~225 kg heavier, more rear-weight-biased distribution (53/47 vs 57/43 — actually more balanced front-to-rear), slightly shorter wheelbase, RWD vs AWD — easier to rotate on throttle but less launch traction, more power oversteer potential, less understeer on entry.
- Naturally aspirated feel despite turbocharging: broad V6 torque, less peaky than the benchmark's turbo, but still less low-end urgency than a V8.
- Tire radius 0.33 m vs coupe 0.315 m; wider rear rubber (245/45R17 optional) — grip target near the roadster's ceiling but with more mass to slow down.
- Long hood, short rear deck: more pitch under braking/acceleration than the benchmark; CoM forward of center aids turn-in but hurts rotation.

## Burnout / launch character

From `docs/m3-burnout.md` (Dec 31): dry standing starts, longitudinal slip, screech/smoke/marks from powered tires.

- **RWD + ~196 lb-ft V6 torque:** rear-wheel burnout easy to initiate, broad torque curve means sustained slip possible without boost lag; rear slip climbs quickly at launch.
- **Launch traction loss:** brief but noticeable; RWD puts all drive torque at the rear, so full-throttle launches light the rears (longer than the light roadster's 1–2 second bark, shorter than the Hellcat's sustained spin). Throttle modulation keeps the launch clean (per m3-burnout.md: peak rear slip fell from 3.04 at full trigger to 0.465 with modulation).
- **Momentum:** ~1,550 kg carries real speed through corners; less tossable than the roadster, more committed once the line is set.
- **Braking:** heavier than the coupe benchmark, longer stopping distance (~38–41 m target vs 34–38 m); brake bias forward, dive noticeable given long wheelbase.

## Interior notes for first-person cam

Roadmap (`docs/roadmap.md`, "Interiors + first-person camera") flags future car models with interior (dash, wheel, seats) for first-person cam. GT-coupe interior character:

- **Seating position:** semi-reclined, legs forward, hip point ~0.42 m above seat — GT touring posture, lower than a sedan but not as low as a pure sports car.
- **Steering wheel:** medium-large diameter (~15–16 in), thicker rim, airbag — touring-oriented, less quick than the roadster's small wheel.
- **Dash:** digital/analog hybrid cluster (Z32 known for early digital dash), central stack with climate and audio, more technology and switches than a lightweight sports car.
- **Pedals:** street-spaced, not heel-toe optimized; shifter (5-speed) with moderate throw between seats.
- **Visibility:** 2+2 layout means a small rear seat and a long hood; forward visibility good over the nose but the A-pillars and wide body reduce edge-reading precision on narrow roads.
- **Footwell:** wide, transmission tunnel between seats but less intrusive than mid-engine; driver centered in LHD.
- **First-person feel:** refined, technological, "GT cockpit" — more insulation and structure between driver and outside; suits a road where pace and comfort matter as much as placement.

## Open questions

- None blocking this spec. Values to be validated against `handling-spec.md` acceptance tests when the archetype is prototyped.
