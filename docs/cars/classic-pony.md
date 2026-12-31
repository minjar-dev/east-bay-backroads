# Classic Pony — fictional archetype spec

**Branch:** `docs/car-specs-fix` · **Status:** research / spec only · **Not in game**
**Inspiration:** Ford Mustang fastback 1969 (Boss 302 / GT), 302 cu in (5.0 L) V8, RWD classic American pony car

> All real-vehicle figures below are sourced from published manufacturer/press specifications and secondary automotive references. This document is a design input only: no badges, names, or likenesses of real cars appear in the game. Values are starting points for tuning, not final numbers.

## Sourced real stats — Ford Mustang fastback 1969

| Parameter | Mustang fastback (~1969) | Source |
|---|---|---|
| Curb weight | ~1,400–1,480 kg (~3,085–3,260 lb) | Ford factory specs; Edmunds used-car specs |
| Power | ~250–290 hp @ 4,600–5,200 rpm | Ford press specs; Car & Driver road tests |
| Torque | ~290–380 lb-ft (~393–515 Nm) @ 3,200–3,800 rpm | Ford press specs; Car & Driver road tests |
| Drivetrain | RWD, 4-speed manual / 3-speed automatic | Ford factory specs |
| Weight distribution | ~55 / 45 (F/R) | Ford / press measurements |
| Wheelbase | 109.0 in (2,769 mm) | Ford factory specs |
| Track (F/R) | ~55.5 / 56.0 in (1,410 / 1,420 mm) | Ford factory specs |
| Tire size | 215/70R14 / 225/70R14 | Ford factory specs; tire sidewall data |
| Tire radius (loaded) | ~0.33 m | Derived from tire size |
| 0–60 mph | ~6.5–7.5 s | Car & Driver / Road & Track road tests |
| 60–0 braking | ~37–42 m (~120–138 ft) | Car & Driver / Road & Track road tests |
| Lateral grip (skidpad) | ~0.78–0.84 g | Car & Driver / Road & Track road tests |
| Dimensions (L × W × H) | 183.6 × 71.2 × 51.0 in | Ford factory specs |

**Sources cited:** Ford Mustang factory specifications (press kit / owner's manual data), Edmunds used-car specification pages, Car and Driver and Road & Track road-test data (1969 model year), tire sidewall size data. No single source provided every figure; where ranges are shown they reflect year/market variation across these sources.

## Translation to handling-spec parameters

Mapped to `docs/handling-spec.md` conventions (v0.1, filed Dec 29 2026) as starting values for a fictional classic-pony archetype. Units in SI per spec.

| Handling-spec parameter | Value | Basis |
|---|---|---|
| Mass | 1,440 kg | Mustang midpoint (~1,400–1,480 kg), rounded |
| Engine | 5.0 L V8, naturally aspirated | Ford 302 / Boss 302 |
| Power | 290 hp (~216 kW) @ 5,200 rpm | Mustang Boss 302 |
| Torque | 290 lb-ft (~393 Nm) @ 3,400 rpm | Mustang Boss 302 |
| Drivetrain | RWD, open diff | Mustang GT |
| Weight distribution | 55 / 45 (F/R) | Sourced |
| Wheelbase | 2.77 m | 2,769 mm |
| Track | 1.41 m (F) / 1.42 m (R) | Sourced |
| CoM height | ~0.55 m | Tall pony-car body, estimate |
| Tire radius | 0.33 m | 215/70R14 loaded radius |
| 0–60 mph target | 6.5–7.5 s | Sourced road tests |
| 60–0 braking target | ~39–44 m (~128–144 ft) | Sourced road tests |
| Lateral grip target | ~0.80–0.84 g dry | Sourced skidpad |
| Suspension frequency | ~1.6–1.9 Hz | Soft live-axle rear suspension |
| Roll angle @ 1 g | ~6–8 deg | Soft suspension, tall body, live axle |

**Translation notes:**
- vs the coupe benchmark (1,325 kg turbo AWD coupe, 57/43 weight, 2.52 m wheelbase): the classic pony is ~115 kg heavier, front-biased (55/45 vs 57/43 — similar distribution but more total front mass), similar wheelbase, RWD vs AWD — understeer-prone on entry (heavy front end, soft suspension), strong low-end V8 torque, less launch traction than AWD, more body roll, slower direction changes.
- Live rear axle = compliant but less precise than independent; wheel hop under hard launch; less predictable cornering over bumps.
- Low-revving V8 = strong low-end torque (290 lb-ft @ 3,400 rpm), lazy high-RPM breath — instant throttle response but peak power late; throttle response instant but peak power arrives late.
- Softer suspension than all other performance archetypes here — most roll, least crisp transient response.
- Tire radius 0.33 m vs coupe 0.315 m; bias-ply-era rubber — grip target near the roadster's ceiling but with much more mass and softer suspension.
- High CoM (~0.55 m) — significant roll and dive.

## Burnout / launch character

From `docs/m3-burnout.md` (Dec 31): dry standing starts, longitudinal slip, screech/smoke/marks from powered tires.

- **RWD + ~290 lb-ft low-RPM V8 torque + live axle:** rear-wheel burnout extremely easy to induce; lots of torque at low RPM, live axle can wheel-hop under hard launch — sustained rear slip possible and smoky.
- **Launch traction loss:** pronounced; RWD puts all ~393 Nm at the rear, live-axle weight transfer helps hook up but wheel-hop can prolong the spin. Full-throttle launches produce a long, smoky rear burnout — longer than the light roadster's 1–2 seconds. Throttle modulation keeps it clean (per m3-burnout.md: peak rear slip fell from 3.04 at full trigger to 0.465 with modulation).
- **Momentum:** ~1,440 kg, soft suspension — carries speed but wallows through transitions; committed cornering, slow direction changes, understeer on entry.
- **Braking:** heavier with softer suspension; longest stopping distance target here (~39–44 m); noticeable brake dive given tall body and live axle.

## Interior notes for first-person cam

Roadmap (`docs/roadmap.md`, "Interiors + first-person camera") flags future car models with interior (dash, wheel, seats) for first-person cam. Classic-pony interior character:

- **Seating position:** upright, bench or bucket seats, hip point ~0.49 m above seat — American pony-car posture, high and upright, legs less extended than a sports car.
- **Steering wheel:** large diameter (~15–16 in), thick rim — leisurely, lots of wheel angle per turn, less quick than the roadster's small wheel.
- **Dash:** simple analog cluster (speedo central or driver-side), minimal switches, basic ergonomics, more plastic and less technology than a European or Japanese sports car.
- **Pedals:** street-spaced, not heel-toe optimized; shifter (4-speed) with long, notchy throw between seats.
- **Visibility:** tall greenhouse, large side glass, but long hood and thick A-pillars reduce forward edge-reading precision on narrow roads.
- **Footwell:** wide, transmission tunnel between seats but not intrusive; driver centered in LHD.
- **First-person feel:** spacious, utilitarian, "American cockpit" — roomy, insulated, lots of structure between driver and outside; suits a road where pace and presence matter more than precision placement.

## Open questions

- None blocking this spec. Values to be validated against `handling-spec.md` acceptance tests when the archetype is prototyped.
