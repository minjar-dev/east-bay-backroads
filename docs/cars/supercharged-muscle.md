# Supercharged Muscle — fictional archetype spec

**Branch:** `docs/car-specs-fix` · **Status:** research / spec only · **Not in game**
**Inspiration:** Ford Shelby GT500 classic (1967–1970), 428 ci (7.0 L) V8, RWD classic blown muscle

> All real-vehicle figures below are sourced from published manufacturer/press specifications and secondary automotive references. This document is a design input only: no badges, names, or likenesses of real cars appear in the game. Values are starting points for tuning, not final numbers.

## Sourced real stats — Ford Shelby GT500 classic (1967–1970)

| Parameter | GT500 (~1967–1970) | Source |
|---|---|---|
| Curb weight | ~1,600–1,700 kg (~3,530–3,750 lb) | Ford factory specs; Edmunds used-car specs |
| Power | ~335–355 hp @ 4,600–5,400 rpm | Ford press specs; Car & Driver road tests |
| Torque | ~420 lb-ft (~570 Nm) @ 3,200 rpm | Ford press specs; Car & Driver road tests |
| Drivetrain | RWD, 4-speed manual (Toploader) | Ford factory specs |
| Weight distribution | ~56 / 44 (F/R) | Ford / press measurements |
| Wheelbase | 109.0 in (2,769 mm) | Ford factory specs |
| Track (F/R) | ~56.5 / 57.0 in (1,435 / 1,445 mm) | Ford factory specs |
| Tire size | 215/70R14 / 235/60R15 | Ford factory specs; tire sidewall data |
| Tire radius (loaded) | ~0.33 m | Derived from tire size |
| 0–60 mph | ~6.0–6.8 s | Car & Driver / Road & Track road tests |
| 60–0 braking | ~37–42 m (~120–138 ft) | Car & Driver / Road & Track road tests |
| Lateral grip (skidpad) | ~0.78–0.84 g | Car & Driver / Road & Track road tests |
| Dimensions (L × W × H) | 183.6 × 71.2 × 51.0 in | Ford factory specs |

**Sources cited:** Ford Shelby GT500 factory specifications (press kit / owner's manual data), Edmunds used-car specification pages, Car and Driver and Road & Track road-test data (1967–1970 model years), tire sidewall size data. No single source provided every figure; where ranges are shown they reflect year/market variation across these sources.

## Translation to handling-spec parameters

Mapped to `docs/handling-spec.md` conventions (v0.1, filed Dec 29 2026) as starting values for a fictional supercharged-muscle archetype. Units in SI per spec.

| Handling-spec parameter | Value | Basis |
|---|---|---|
| Mass | 1,650 kg | GT500 midpoint (~1,600–1,700 kg), rounded |
| Engine | 7.0 L V8, naturally aspirated (big-block "blown" muscle) | Ford FE 428 |
| Power | 355 hp (~265 kW) @ 5,400 rpm | Shelby GT500 |
| Torque | 420 lb-ft (~570 Nm) @ 3,200 rpm | Shelby GT500 |
| Drivetrain | RWD, open diff | GT500 |
| Weight distribution | 56 / 44 (F/R) | Sourced |
| Wheelbase | 2.77 m | 2,769 mm |
| Track | 1.44 m (F) / 1.45 m (R) | Sourced |
| CoM height | ~0.57 m | Tall heavy muscle-car body, estimate |
| Tire radius | 0.33 m | 215/70R14 loaded radius |
| 0–60 mph target | 6.0–6.8 s | Sourced road tests |
| 60–0 braking target | ~39–44 m (~128–144 ft) | Sourced road tests |
| Lateral grip target | ~0.80–0.84 g dry | Sourced skidpad |
| Suspension frequency | ~1.6–1.9 Hz | Soft muscle-car suspension |
| Roll angle @ 1 g | ~6–8 deg | Soft suspension, tall/heavy body |

**Translation notes:**
- vs the coupe benchmark (1,325 kg turbo AWD coupe, 57/43 weight, 2.52 m wheelbase): the GT500 is ~325 kg heavier, front-biased (56/44 vs 57/43 — similar distribution but much more total front mass), similar wheelbase, RWD vs AWD — understeer-prone on entry (heavy front end, soft suspension), devastating low-end torque, less launch traction than AWD, more body roll, slower direction changes.
- Big-block V8 = strong low-end torque (420 lb-ft @ 3,200 rpm), lazy high-RPM breath — instant throttle response but peak power late; torque overwhelms grip easily.
- Soft live-axle rear suspension = compliant but less precise than independent; wheel hop under hard launch; less predictable cornering over bumps.
- Tire radius 0.33 m vs coupe 0.315 m; bias-ply-era rubber narrower than modern performance tires — grip target near the roadster's ceiling but with far more mass and softer suspension.
- Highest CoM of the performance archetypes (~0.57 m) — significant roll and dive.

## Burnout / launch character

From `docs/m3-burnout.md` (Dec 31): dry standing starts, longitudinal slip, screech/smoke/marks from powered tires.

- **RWD + ~420 lb-ft big-block torque at low RPM:** rear-wheel burnout extremely easy to induce and sustain; lots of torque at low RPM overwhelms the rear tires; live axle can wheel-hop under hard launch — sustained rear slip possible and smoky.
- **Launch traction loss:** pronounced; RWD puts all ~570 Nm at the rear, live-axle weight transfer helps hook up but wheel-hop can prolong the spin. Full-throttle launches produce a long, smoky rear burnout — longer than the light roadster's 1–2 seconds. Throttle modulation keeps it clean (per m3-burnout.md: peak rear slip fell from 3.04 at full trigger to 0.465 with modulation).
- **Momentum:** ~1,650 kg, soft suspension — carries speed but wallows through transitions; committed cornering, slow direction changes, understeer on entry.
- **Braking:** heavier with softer suspension; longest stopping distance target here (~39–44 m); noticeable brake dive given tall body and live axle.

## Interior notes for first-person cam

Roadmap (`docs/roadmap.md`, "Interiors + first-person camera") flags future car models with interior (dash, wheel, seats) for first-person cam. Supercharged-muscle interior character:

- **Seating position:** upright, bench or bucket seats, hip point ~0.49 m above seat — American muscle-car posture, high and upright, legs not extended.
- **Steering wheel:** large diameter (~15–16 in), thick rim, thin-spoke classic wheel — leisurely, lots of wheel angle per turn, less quick than the roadster's small wheel.
- **Dash:** simple analog cluster (speedo central or driver-side), minimal switches, basic ergonomics, more chrome and less technology than European or Japanese sports cars.
- **Pedals:** street-spaced, not heel-toe optimized; shifter (4-speed Toploader) with long, notchy throw between seats.
- **Visibility:** tall greenhouse, large side glass, but long hood and thick A-pillars reduce forward edge-reading precision on narrow roads; the car feels wide.
- **Footwell:** wide, transmission tunnel between seats but not intrusive; driver centered in LHD.
- **First-person feel:** spacious, utilitarian, "American muscle cockpit" — roomy, insulated, lots of structure between driver and outside; suits a road where raw power and presence matter more than precision placement.

## Open questions

- None blocking this spec. Values to be validated against `handling-spec.md` acceptance tests when the archetype is prototyped.
