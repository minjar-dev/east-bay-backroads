# Rear-Engine Sports — fictional archetype spec

**Branch:** `docs/car-specs-2` · **Status:** research / spec only · **Not in game**
**Inspiration:** Porsche 911 (993 / 996 generations, ~1994–2004), rear-mounted flat-6 sports car

> All real-vehicle figures below are sourced from published manufacturer/press specifications and secondary automotive references. This document is a design input only: no badges, names, or likenesses of real cars appear in the game. Values are starting points for tuning, not final numbers.

## Sourced real stats — Porsche 911 (993 / 996)

| Parameter | 993 / 996 (~1994–2004) | Source |
|---|---|---|
| Curb weight | ~1,350–1,410 kg (~2,975–3,110 lb) | Porsche factory specs; Edmunds used-car specs |
| Power | ~282–300 hp @ 6,100 rpm | Porsche press specs; Car & Driver road tests |
| Torque | ~258–284 lb-ft (~350–385 Nm) @ 5,250 rpm | Porsche press specs; Car & Driver road tests |
| Drivetrain | RWD (or AWD on 4 variants), 5/6-speed manual | Porsche factory specs |
| Weight distribution | ~38 / 62 (F/R) | Porsche / press measurements |
| Wheelbase | 2,270–2,350 mm (89.4–92.5 in) | Porsche factory specs |
| Track (F/R) | ~1,440 / 1,460 mm | Porsche factory specs |
| Tire size | 205/55ZR16 / 225/50ZR16 | Porsche factory specs; tire sidewall data |
| Tire radius (loaded) | ~0.31 m | Derived from tire size |
| 0–60 mph | ~5.2–5.7 s | Car & Driver / Road & Track road tests |
| 60–0 braking | ~32–36 m (~105–120 ft) | Car & Driver / Road & Track road tests |
| Lateral grip (skidpad) | ~0.85–0.90 g | Car & Driver / Road & Track road tests |
| Dimensions (L × W × H) | ~4,225 × 1,720 × 1,300 mm | Porsche factory specs |

**Sources cited:** Porsche 911 factory specifications (press kit / owner's manual data), Edmunds used-car specification pages, Car and Driver and Road & Track road-test data (1994–2004 model years), tire sidewall size data. No single source provided every figure; where ranges are shown they reflect year/market variation across these sources.

## Translation to handling-spec parameters

Mapped to `docs/handling-spec.md` conventions (v0.1, filed Dec 29 2026) as starting values for a fictional rear-engine-sports archetype. Units in SI per spec.

| Handling-spec parameter | Value | Basis |
|---|---|---|
| Mass | 1,375 kg | 911 midpoint (~1,350–1,410 kg), rounded |
| Engine | 3.6–3.8 L flat-6, naturally aspirated | 993 / 996 M96/M64 |
| Power | 282 hp (~210 kW) @ 6,100 rpm | 911 Carrera |
| Torque | 258 lb-ft (~350 Nm) @ 5,250 rpm | 911 Carrera |
| Drivetrain | RWD, open diff | 911 Carrera |
| Weight distribution | 38 / 62 (F/R) | Sourced |
| Wheelbase | 2.31 m | midpoint ~2,310 mm |
| Track | 1.44 m (F) / 1.46 m (R) | Sourced |
| CoM height | ~0.48 m | Low two-door sports car, estimate |
| Tire radius | 0.31 m | 205/55ZR16 loaded radius |
| 0–60 mph target | 5.2–5.7 s | Sourced road tests |
| 60–0 braking target | ~34–38 m (~112–125 ft) | Sourced road tests |
| Lateral grip target | ~0.87–0.90 g dry | Sourced skidpad |
| Suspension frequency | ~2.0–2.3 Hz | Firm sports-car suspension |
| Roll angle @ 1 g | ~3–5 deg | Stiff suspension, low body |

**Translation notes:**
- vs the coupe benchmark (1,325 kg turbo AWD coupe, 57/43 weight, 2.52 m wheelbase): the rear-engine sports car is ~50 kg heavier, radically rear-biased (38/62 vs 57/43), shorter wheelbase (2.31 m vs 2.52 m), RWD vs AWD — extremely eager to rotate, lift-off oversteer prone, strong rear traction under acceleration, pendulum effect (rear weight swings) makes corrections tricky, snap oversteer risk if mishandled.
- Short wheelbase + rear mass = quick direction changes but less stability; the pendulum effect can turn a small slide into a spin faster than mid/front-engine layouts.
- Tire radius 0.31 m vs coupe 0.315 m; narrower front (205) encourages turn-in, wider rear (225) aids traction.
- Low CoM for the class but rear weight makes roll/pitch behavior unusual — more squat under acceleration, more dive sensitivity.

## Burnout / launch character

From `docs/m3-burnout.md` (Dec 31): dry standing starts, longitudinal slip, screech/smoke/marks from powered tires.

- **RWD + ~258 lb-ft + rear weight over drive wheels:** excellent launch traction naturally — the rear tires are heavily loaded, so wheelspin is harder to induce than lighter RWD cars; when it does happen, rear slip climbs but the load helps re-grip quickly.
- **Launch traction loss:** mild and brief; full-throttle launches produce a short rear bark (similar to or shorter than the light roadster's 1–2 seconds), then hooks up as load transfers rearward (already rear-loaded). Throttle modulation keeps it clean (per m3-burnout.md: peak rear slip fell from 3.04 at full trigger to 0.465 with modulation).
- **Momentum:** ~1,375 kg, short wheelbase — quick to rotate and change direction; carries momentum well but the rear-weight pendulum makes corrections feel abrupt.
- **Braking:** light weight helps stopping distance (~34–38 m target); rear weight means less front bias needed, but the short wheelbase makes dive/pitch more noticeable.

## Interior notes for first-person cam

Roadmap (`docs/roadmap.md`, "Interiors + first-person camera") flags future car models with interior (dash, wheel, seats) for first-person cam. Rear-engine sports interior character:

- **Seating position:** low, legs slightly forward, hip point ~0.40 m above seat — classic sports-car posture, close to the floor.
- **Steering wheel:** small-diameter (~14–15 in), thin rim, minimal dish — quick, communicative, iconic wheel.
- **Dash:** iconic 911 layout — five-dial instrument cluster (tach center, speedo right, flanked by gauges), center vents, minimal switches, air-cooled simplicity (993) or early water-cooled tech (996).
- **Pedals:** close-set, heel-toe friendly; shifter (5/6-speed) with short, mechanical throw between seats.
- **Visibility:** excellent forward visibility over a short hood (engine in rear = no long bonnet), low beltline, large glass, minimal A-pillar intrusion.
- **Footwell:** narrow, transmission tunnel between seats; driver centered in LHD but shifter close.
- **First-person feel:** airy, mechanical, "driver's cockpit" — minimal structure between driver and outside, short hood means great edge-reading; suits a touge road where placement and edge-reading matter most.

## Open questions

- None blocking this spec. Values to be validated against `handling-spec.md` acceptance tests when the archetype is prototyped.
