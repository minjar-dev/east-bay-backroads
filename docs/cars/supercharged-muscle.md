# Supercharged Muscle — fictional archetype spec

**Branch:** `docs/car-specs-2` · **Status:** research / spec only · **Not in game**
**Inspiration:** Dodge Challenger SRT Hellcat (2015+), 6.2 L supercharged V8, RWD American muscle car

> All real-vehicle figures below are sourced from published manufacturer/press specifications and secondary automotive references. This document is a design input only: no badges, names, or likenesses of real cars appear in the game. Values are starting points for tuning, not final numbers.

## Sourced real stats — Dodge Challenger SRT Hellcat

| Parameter | Challenger SRT Hellcat (2015+) | Source |
|---|---|---|
| Curb weight | ~2,060–2,100 kg (~4,540–4,630 lb) | Dodge factory specs; Edmunds used-car specs |
| Power | ~707 hp @ 6,000 rpm | Dodge press specs; Car & Driver road tests |
| Torque | ~650 lb-ft (~881 Nm) @ 4,000 rpm | Dodge press specs; Car & Driver road tests |
| Drivetrain | RWD, 6-speed manual / 8-speed automatic | Dodge factory specs |
| Weight distribution | ~55 / 45 (F/R) | Dodge / press measurements |
| Wheelbase | 2,950 mm (116.1 in) | Dodge factory specs |
| Track (F/R) | ~1,620 / 1,625 mm | Dodge factory specs |
| Tire size | 275/40ZR20 / 305/35ZR20 | Dodge factory specs; tire sidewall data |
| Tire radius (loaded) | ~0.34 m | Derived from tire size |
| 0–60 mph | ~3.6–4.0 s | Car & Driver / Road & Track road tests |
| 60–0 braking | ~33–38 m (~108–125 ft) | Car & Driver / Road & Track road tests |
| Lateral grip (skidpad) | ~0.88–0.93 g | Car & Driver / Road & Track road tests |
| Dimensions (L × W × H) | ~5,015 × 1,915 × 1,460 mm | Dodge factory specs |

**Sources cited:** Dodge Challenger SRT Hellcat factory specifications (press kit / owner's manual data), Edmunds used-car specification pages, Car and Driver and Road & Track road-test data (2015+ model years), tire sidewall size data. No single source provided every figure; where ranges are shown they reflect year/market variation across these sources.

## Translation to handling-spec parameters

Mapped to `docs/handling-spec.md` conventions (v0.1, filed Dec 29 2026) as starting values for a fictional supercharged-muscle archetype. Units in SI per spec.

| Handling-spec parameter | Value | Basis |
|---|---|---|
| Mass | 2,075 kg | Hellcat midpoint (~2,060–2,100 kg), rounded |
| Engine | 6.2 L V8, supercharged | Hellcat HEMI |
| Power | 707 hp (~527 kW) @ 6,000 rpm | Hellcat |
| Torque | 650 lb-ft (~881 Nm) @ 4,000 rpm | Hellcat |
| Drivetrain | RWD, open diff | Hellcat |
| Weight distribution | 55 / 45 (F/R) | Sourced |
| Wheelbase | 2.95 m | 2,950 mm |
| Track | 1.62 m (F) / 1.63 m (R) | Sourced |
| CoM height | ~0.56 m | Tall, heavy muscle-car body, estimate |
| Tire radius | 0.34 m | 275/40ZR20 loaded radius |
| 0–60 mph target | 3.6–4.0 s | Sourced road tests |
| 60–0 braking target | ~35–40 m (~115–131 ft) | Sourced road tests |
| Lateral grip target | ~0.90–0.93 g dry | Sourced skidpad |
| Suspension frequency | ~1.8–2.1 Hz | Muscle-car suspension, soft/firm compromise |
| Roll angle @ 1 g | ~5–7 deg | Soft suspension, tall/heavy body |

**Translation notes:**
- vs the coupe benchmark (1,325 kg turbo AWD coupe, 57/43 weight, 2.52 m wheelbase): the supercharged muscle car is ~750 kg heavier — by far the heaviest archetype here — front-biased (55/45 vs 57/43), much longer wheelbase (2.95 m vs 2.52 m), RWD vs AWD — massive understeer on entry (heavy front end, soft suspension), devastating straight-line thrust, least launch traction of all RWD cars relative to power, slowest direction changes, longest braking distances.
- Supercharged V8 = instant, enormous torque across the whole range (no lag, no peakiness) — overwhelming low-end urge unlike any other archetype; throttle must be feathered constantly.
- Widest tires here (275 front / 305 rear, 20-inch) — highest grip target but still insufficient for the power; power oversteer easy and sustained, burnouts prolonged.
- Long wheelbase + tall body + high CoM = significant pitch and roll, slow transient response, committed cornering.
- Tire radius 0.34 m vs coupe 0.315 m; largest wheels/tires of any archetype.

## Burnout / launch character

From `docs/m3-burnout.md` (Dec 31): dry standing starts, longitudinal slip, screech/smoke/marks from powered tires.

- **RWD + ~650 lb-ft supercharged torque at low RPM:** rear-wheel burnout trivial to induce and sustain; enormous instant torque overwhelms even wide rear tires (305/35ZR20); wheelspin can be held indefinitely with throttle.
- **Launch traction loss:** severe and prolonged; RWD puts all ~881 Nm at the rear, full-throttle launches produce a long, smoke-filled rear burnout — the longest of any archetype here, far beyond the light roadster's 1–2 second bark. Throttle modulation is essential to launch cleanly (per m3-burnout.md: peak rear slip fell from 3.04 at full trigger to 0.465 with modulation — but with this much power even modulated slip stays high).
- **Momentum:** ~2,075 kg carries enormous speed but changes direction like a ship; once committed to a line, nearly impossible to correct mid-corner.
- **Braking:** heaviest car here; longest stopping distance (~35–40 m target despite large brakes); significant brake dive given tall body and weight.

## Interior notes for first-person cam

Roadmap (`docs/roadmap.md`, "Interiors + first-person camera") flags future car models with interior (dash, wheel, seats) for first-person cam. Supercharged-muscle interior character:

- **Seating position:** upright, commanding, hip point ~0.50 m above seat — American muscle-car posture, high, commanding, legs not extended.
- **Steering wheel:** large diameter (~15–16 in), thick rim, airbag, multi-function controls — leisurely, lots of wheel angle per turn, less quick than the roadster's small wheel.
- **Dash:** simple analog cluster (speedo central), center stack with climate/audio, basic switches, more plastic and less technology than European or Japanese sports cars.
- **Pedals:** street-spaced, not heel-toe optimized; shifter (6-speed manual or 8-speed auto) with long throw between seats.
- **Visibility:** tall greenhouse, large side glass, but very long hood and thick A-pillars — poor forward edge-reading precision on narrow roads; the car feels wide.
- **Footwell:** wide, transmission tunnel between seats but not intrusive; driver centered in LHD.
- **First-person feel:** spacious, insulated, "American muscle cockpit" — roomy, lots of structure between driver and outside; suits a road where raw power and presence matter more than precision placement.

## Open questions

- None blocking this spec. Values to be validated against `handling-spec.md` acceptance tests when the archetype is prototyped.
