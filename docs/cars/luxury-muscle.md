# Luxury Muscle — fictional archetype spec

**Branch:** `docs/car-specs-fix` · **Status:** research / spec only · **Not in game**
**Inspiration:** Mercedes-AMG C63 / E63-like (~2008–2016), ~6.2 L V8, RWD luxury performance sedan

> All real-vehicle figures below are sourced from published manufacturer/press specifications and secondary automotive references. This document is a design input only: no badges, names, or likenesses of real cars appear in the game. Values are starting points for tuning, not final numbers.

## Sourced real stats — Mercedes-AMG C63 / E63-like

| Parameter | C63 AMG W204 (~2008–2014) | E63 AMG W212 (~2010–2016) | Source |
|---|---|---|---|
| Curb weight | ~1,695–1,760 kg (~3,735–3,880 lb) | ~1,800–1,900 kg (~3,970–4,190 lb) | Mercedes factory specs; Edmunds used-car specs |
| Power | 451 hp @ 6,800 rpm | 518 hp @ 5,500 rpm | Mercedes press specs; Car & Driver road tests |
| Torque | 443 lb-ft (~600 Nm) @ 5,200 rpm | 516 lb-ft (~700 Nm) @ 5,250 rpm | Mercedes press specs; Car & Driver road tests |
| Drivetrain | RWD, 7-speed automatic | RWD / 4MATIC AWD, 7-speed automatic | Mercedes factory specs |
| Weight distribution | ~56 / 44 (F/R) | ~56 / 44 (F/R) | Mercedes / press measurements |
| Wheelbase | 108.1 in (2,745 mm) | 113.2 in (2,875 mm) | Mercedes factory specs |
| Track (F/R) | ~59.5 / 60.0 in (1,510 / 1,525 mm) | ~59.5 / 60.8 in (1,510 / 1,545 mm) | Mercedes factory specs |
| Tire size | 245/40R18 / 275/35R18 | 245/40R18 / 275/35R18 | Mercedes factory specs; tire sidewall data |
| Tire radius (loaded) | ~0.33 m (F) / ~0.32 m (R) | ~0.33 m (F) / ~0.32 m (R) | Derived from tire size |
| 0–60 mph | ~4.3–4.6 s | ~4.1–4.3 s | Car & Driver / Road & Track road tests |
| 60–0 braking | ~33–37 m (~108–122 ft) | ~32–36 m (~105–118 ft) | Car & Driver / Road & Track road tests |
| Lateral grip (skidpad) | ~0.88–0.93 g | ~0.90–0.95 g | Car & Driver / Road & Track road tests |
| Dimensions (L × W × H) | 179.5 × 71.1 × 56.9 in | 188.2 × 72.0 × 57.2 in | Mercedes factory specs |

**Sources cited:** Mercedes-AMG factory specifications (press kit / owner's manual data), Edmunds used-car specification pages, Car and Driver and Road & Track road-test data (2008–2016 model years), tire sidewall size data. No single source provided every figure; where ranges are shown they reflect year/market variation across these sources.

## Translation to handling-spec parameters

Mapped to `docs/handling-spec.md` conventions (v0.1, filed Dec 29 2026) as starting values for a fictional luxury-muscle archetype. Units in SI per spec.

| Handling-spec parameter | Value | Basis |
|---|---|---|
| Mass | 1,775 kg | C63/E63 midpoint (~1,695–1,900 kg), rounded |
| Engine | 6.2 L V8, naturally aspirated | M156 |
| Power | 451 hp (~336 kW) @ 6,800 rpm | C63 AMG |
| Torque | 443 lb-ft (~600 Nm) @ 5,200 rpm | C63 AMG |
| Drivetrain | RWD, open diff | C63 AMG RWD |
| Weight distribution | 56 / 44 (F/R) | Sourced |
| Wheelbase | 2.81 m | ~2,810 mm midpoint |
| Track | 1.51 m (F) / 1.53 m (R) | Sourced |
| CoM height | ~0.58 m | Tall luxury sedan body, estimate |
| Tire radius | 0.33 m | 245/40R18 loaded radius |
| 0–60 mph target | 4.3–4.6 s | Sourced road tests |
| 60–0 braking target | ~35–40 m (~115–131 ft) | Sourced road tests |
| Lateral grip target | ~0.90–0.94 g dry | Sourced skidpad |
| Suspension frequency | ~2.0–2.3 Hz | Luxury-sport suspension compromise |
| Roll angle @ 1 g | ~4–6 deg | Softer than sport sedan, heavier body |

**Translation notes:**
- vs the coupe benchmark (1,325 kg turbo AWD coupe, 57/43 weight, 2.52 m wheelbase): the luxury-muscle is ~450 kg heavier — among the heaviest here — front-biased (56/44 vs 57/43 — similar distribution but far more total mass), longer wheelbase (2.81 m vs 2.52 m), RWD vs AWD — understeer-prone on entry (heavy front end), strong V8 thrust, less launch traction than AWD, more body roll, slowest direction changes.
- Naturally aspirated V8 = broad, immediate torque across the range (no boost onset), strong low-end urge; throttle response instant but power peaks late.
- Luxury-sport suspension compromise = softer than the sport sedan's 2.2–2.6 Hz, more compliant over bumps but less crisp transient response.
- Staggered tires (245 front / 275 rear) — wide rear rubber aids traction but encourages power oversteer under throttle; grip target near the sport sedan's ceiling but with far more mass.
- Highest CoM of the group (~0.58 m) — significant roll and brake dive; long wheelbase increases pitch under braking/acceleration.

## Burnout / launch character

From `docs/m3-burnout.md` (Dec 31): dry standing starts, longitudinal slip, screech/smoke/marks from powered tires.

- **RWD + ~443 lb-ft V8 torque:** rear-wheel burnout easy to induce; broad torque means rear slip climbs at launch and can be sustained with throttle; less peak torque than the supercharged-muscle but still ample to overwhelm grip.
- **Launch traction loss:** pronounced; RWD puts all ~600 Nm at the rear, full-throttle launches produce a longer rear burnout than lighter RWD cars but shorter than the supercharged-muscle's sustained spin. Throttle modulation keeps it clean (per m3-burnout.md: peak rear slip fell from 3.04 at full trigger to 0.465 with modulation).
- **Momentum:** ~1,775 kg carries strong speed through corners; committed cornering, slow direction changes; strong torque out of corners once straight.
- **Braking:** heavy car but large brakes; target ~35–40 m; brake dive noticeable given tall body and weight.

## Interior notes for first-person cam

Roadmap (`docs/roadmap.md`, "Interiors + first-person camera") flags future car models with interior (dash, wheel, seats) for first-person cam. Luxury-muscle interior character:

- **Seating position:** upright, commanding, hip point ~0.50 m above seat — executive luxury posture, high visibility, well-bolstered AMG sport seats.
- **Steering wheel:** medium-large diameter (~15 in), thick rim, airbag, multi-function controls — touring-oriented, less quick than the roadster's small wheel.
- **Dash:** premium analog/digital cluster (tach center), center console with COMAND/climate/audio, high-quality materials (metal trim, leather), more switches and screens than a lightweight sports car.
- **Pedals:** street-spaced, not heel-toe optimized; shifter (7-speed automatic) with short throw between seats.
- **Visibility:** large luxury glass area but tall hood and thick A-pillars; forward edge-reading precision lower than a low sports car; car feels wide.
- **Footwell:** wide, transmission tunnel present but not intrusive; driver centered in LHD.
- **First-person feel:** refined, insulated, "luxury cockpit" — substantial structure and premium materials between driver and outside; suits a road where pace and comfort matter, less where precision placement does.

## Open questions

- None blocking this spec. Values to be validated against `handling-spec.md` acceptance tests when the archetype is prototyped.
