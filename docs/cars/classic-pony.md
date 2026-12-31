# Classic Pony — fictional archetype spec

**Branch:** `docs/car-specs-2` · **Status:** research / spec only · **Not in game**
**Inspiration:** Ford Mustang GT (fox-body / SN-95, ~1987–2004), 5.0 L V8, RWD American pony car

> All real-vehicle figures below are sourced from published manufacturer/press specifications and secondary automotive references. This document is a design input only: no badges, names, or likenesses of real cars appear in the game. Values are starting points for tuning, not final numbers.

## Sourced real stats — Ford Mustang GT (fox-body / SN-95)

| Parameter | Mustang GT (~1987–2004) | Source |
|---|---|---|
| Curb weight | ~1,420–1,490 kg (~3,130–3,285 lb) | Ford factory specs; Edmunds used-car specs |
| Power | ~225 hp @ 4,200–4,600 rpm | Ford press specs; Car & Driver road tests |
| Torque | ~300 lb-ft (~407 Nm) @ 3,200 rpm | Ford press specs; Car & Driver road tests |
| Drivetrain | RWD, 5-speed manual / 4-speed automatic | Ford factory specs |
| Weight distribution | ~55 / 45 (F/R) | Ford / press measurements |
| Wheelbase | 2,565 mm (101.0 in) | Ford factory specs |
| Track (F/R) | ~1,490 / 1,500 mm | Ford factory specs |
| Tire size | 225/55R16 / 245/45ZR17 | Ford factory specs; tire sidewall data |
| Tire radius (loaded) | ~0.33 m | Derived from tire size |
| 0–60 mph | ~6.0–6.8 s | Car & Driver / Road & Track road tests |
| 60–0 braking | ~37–41 m (~120–135 ft) | Car & Driver / Road & Track road tests |
| Lateral grip (skidpad) | ~0.78–0.84 g | Car & Driver / Road & Track road tests |
| Dimensions (L × W × H) | ~4,485 × 1,835 × 1,300 mm | Ford factory specs |

**Sources cited:** Ford Mustang factory specifications (press kit / owner's manual data), Edmunds used-car specification pages, Car and Driver and Road & Track road-test data (1987–2004 model years), tire sidewall size data. No single source provided every figure; where ranges are shown they reflect year/market variation across these sources.

## Translation to handling-spec parameters

Mapped to `docs/handling-spec.md` conventions (v0.1, filed Dec 29 2026) as starting values for a fictional classic-pony archetype. Units in SI per spec.

| Handling-spec parameter | Value | Basis |
|---|---|---|
| Mass | 1,450 kg | Mustang midpoint (~1,420–1,490 kg), rounded |
| Engine | 5.0 L V8, naturally aspirated | Mustang 5.0 |
| Power | 225 hp (~168 kW) @ 4,200–4,600 rpm | Mustang GT 5.0 |
| Torque | 300 lb-ft (~407 Nm) @ 3,200 rpm | Mustang GT 5.0 |
| Drivetrain | RWD, open diff | Mustang GT |
| Weight distribution | 55 / 45 (F/R) | Sourced |
| Wheelbase | 2.57 m | 2,565 mm |
| Track | 1.49 m (F) / 1.50 m (R) | Sourced |
| CoM height | ~0.53 m | Tall pony-car body, estimate |
| Tire radius | 0.33 m | 225/55R16 loaded radius |
| 0–60 mph target | 6.0–6.8 s | Sourced road tests |
| 60–0 braking target | ~39–43 m (~128–141 ft) | Sourced road tests |
| Lateral grip target | ~0.80–0.84 g dry | Sourced skidpad |
| Suspension frequency | ~1.6–1.9 Hz | Soft live-axle rear suspension |
| Roll angle @ 1 g | ~6–8 deg | Soft suspension, tall body, live axle |

**Translation notes:**
- vs the coupe benchmark (1,325 kg turbo AWD coupe, 57/43 weight, 2.52 m wheelbase): the classic pony is ~125 kg heavier, front-biased (55/45 vs 57/43 — actually similar distribution but more total front mass), similar wheelbase, RWD vs AWD — understeer-prone on entry (heavy front end, soft suspension), strong low-end V8 torque, less launch traction than AWD, more body roll, slower direction changes.
- Live rear axle (fox/SN-95) = compliant but less precise than independent; wheel hop under hard launch, less predictable cornering over bumps.
- Low-revving V8 = strong low-end torque (300 lb-ft @ 3,200 rpm), lazy high-RPM breath — different from the benchmark's high-revving turbo; throttle response instant but peak power late.
- Softer suspension than all other performance archetypes here — most roll, least crisp transient response.
- Tire radius 0.33 m vs coupe 0.315 m; wider optional rear rubber (245/45ZR17) — grip target near the roadster's ceiling but with much more mass and softer suspension.

## Burnout / launch character

From `docs/m3-burnout.md` (Dec 31): dry standing starts, longitudinal slip, screech/smoke/marks from powered tires.

- **RWD + ~300 lb-ft low-RPM V8 torque + live axle:** rear-wheel burnout extremely easy to induce; lots of torque at low RPM, live axle can wheel-hop under hard launch — sustained rear slip possible and smoky.
- **Launch traction loss:** pronounced; RWD puts all ~407 Nm at the rear, live axle weight transfer helps hook up but wheel-hop can prolong the spin. Full-throttle launches produce a long, smoky rear burnout — longer than the light roadster's 1–2 seconds, comparable to the v8-sports. Throttle modulation keeps it clean (per m3-burnout.md: peak rear slip fell from 3.04 at full trigger to 0.465 with modulation).
- **Momentum:** ~1,450 kg, soft suspension — carries speed but wallows through transitions; committed cornering, slow direction changes, understeer on entry.
- **Braking:** heavier with softer suspension; longest stopping distance target here (~39–43 m); noticeable brake dive given tall body and live axle.

## Interior notes for first-person cam

Roadmap (`docs/roadmap.md`, "Interiors + first-person camera") flags future car models with interior (dash, wheel, seats) for first-person cam. Classic-pony interior character:

- **Seating position:** upright, bench or bucket seats, hip point ~0.48 m above seat — American pony-car posture, high and upright, legs less extended than a sports car.
- **Steering wheel:** large diameter (~15–16 in), thick rim, airbag (later models) — leisurely, less quick than the roadster's small wheel; lots of wheel angle per turn.
- **Dash:** simple analog cluster (speedo central or driver-side), minimal switches, basic ergonomics, more plastic and less technology than a German or Japanese sports car.
- **Pedals:** street-spaced, not heel-toe optimized; shifter (5-speed) with long, notchy throw between seats.
- **Visibility:** tall greenhouse, large side glass, but long hood and thick A-pillars reduce forward edge-reading precision on narrow roads.
- **Footwell:** wide, transmission tunnel between seats but not intrusive; driver centered in LHD.
- **First-person feel:** spacious, utilitarian, "American cockpit" — roomy, insulated, lots of structure between driver and outside; suits a road where pace and presence matter more than precision placement.

## Open questions

- None blocking this spec. Values to be validated against `handling-spec.md` acceptance tests when the archetype is prototyped.
