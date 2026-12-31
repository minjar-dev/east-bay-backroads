# Rally Sedan — fictional archetype spec

**Branch:** `docs/car-specs-2` · **Status:** research / spec only · **Not in game**
**Inspiration:** Subaru Impreza WRX STI (GC/GF chassis, ~1999–2007), AWD turbo rally-bred sedan

> All real-vehicle figures below are sourced from published manufacturer/press specifications and secondary automotive references. This document is a design input only: no badges, names, or likenesses of real cars appear in the game. Values are starting points for tuning, not final numbers.

## Sourced real stats — Subaru Impreza WRX STI (GC/GF)

| Parameter | GC8/GF STI (~1999–2007) | Source |
|---|---|---|
| Curb weight | ~1,475–1,560 kg (~3,250–3,440 lb) | Subaru press specs; Edmunds used-car specs |
| Power | ~280–300 hp @ 6,000 rpm (JDM ~280 hp agreed) | Subaru press specs; Car & Driver road tests |
| Torque | ~289–309 lb-ft (~392–419 Nm) @ 4,000 rpm | Subaru press specs; Car & Driver road tests |
| Drivetrain | AWD, 5-speed manual (6-speed on later STI) | Subaru press specs |
| Center diff | Driver-adjustable (auto/mechanical) | Subaru press specs |
| Weight distribution | ~58 / 42 (F/R) | Subaru / press measurements |
| Wheelbase | 2,565 mm (101.0 in) | Subaru factory specs |
| Track (F/R) | ~1,480 / 1,485 mm | Subaru factory specs |
| Tire size | 225/45R17 | Subaru factory specs; tire sidewall data |
| Tire radius (loaded) | ~0.32 m | Derived from tire size |
| 0–60 mph | ~5.0–5.5 s | Car & Driver / Road & Track road tests |
| 60–0 braking | ~35–38 m (~115–125 ft) | Car & Driver / Road & Track road tests |
| Lateral grip (skidpad) | ~0.85–0.92 g | Car & Driver / Road & Track road tests |
| Dimensions (L × W × H) | ~4,435 × 1,735 × 1,460 mm | Subaru factory specs |

**Sources cited:** Subaru Impreza WRX STI factory specifications (press kit / owner's manual data), Edmunds used-car specification pages, Car and Driver and Road & Track road-test data (1999–2007 model years), tire sidewall size data. No single source provided every figure; where ranges are shown they reflect year/market variation across these sources.

## Translation to handling-spec parameters

Mapped to `docs/handling-spec.md` conventions (v0.1, filed Dec 29 2026) as starting values for a fictional rally-sedan archetype. Units in SI per spec.

| Handling-spec parameter | Value | Basis |
|---|---|---|
| Mass | 1,500 kg | STI midpoint (~1,475–1,560 kg), rounded |
| Engine | 2.0–2.5 L turbo flat-4 | EJ20/EJ25 STI |
| Power | 280 hp (~209 kW) @ 6,000 rpm | JDM-agreed STI output |
| Torque | 290 lb-ft (~393 Nm) @ 4,000 rpm | STI |
| Drivetrain | AWD, center diff adjustable | STI DCCD |
| Weight distribution | 58 / 42 (F/R) | Sourced |
| Wheelbase | 2.57 m | 2,565 mm |
| Track | 1.48 m (F) / 1.49 m (R) | Sourced |
| CoM height | ~0.55 m | Tall sedan body, estimate |
| Tire radius | 0.32 m | 225/45R17 loaded radius |
| 0–60 mph target | 5.0–5.5 s | Sourced road tests |
| 60–0 braking target | ~36–39 m (~118–128 ft) | Sourced road tests |
| Lateral grip target | ~0.88–0.92 g dry | Sourced skidpad |
| Suspension frequency | ~2.0–2.3 Hz | Firm rally-derived suspension |
| Roll angle @ 1 g | ~3–5 deg | Stiff suspension, taller body |

**Translation notes:**
- vs the coupe benchmark (1,325 kg turbo AWD coupe, 57/43 weight, 2.52 m wheelbase): the rally sedan is ~175 kg heavier, more front-biased (58/42 vs 57/43), slightly longer wheelbase, taller body with higher CoM — more understeer-prone on entry, stronger AWD traction off corners, more body roll, longer braking distances.
- AWD with adjustable center diff: strong launch traction, power oversteer tunable via diff bias; sustained high slip possible (diff can lock).
- Tire radius 0.32 m vs coupe 0.315 m; wider, lower-profile rubber (225/45R17) — higher grip target than the roadster's 0.82–0.86 g.
- Suspension firmer than coupe's 1.9/2.0 Hz despite taller body; rally tuning favors control over comfort.

## Burnout / launch character

From `docs/m3-burnout.md` (Dec 31): dry standing starts, longitudinal slip, screech/smoke/marks from powered tires.

- **AWD + ~290 lb-ft:** both axles powered, so standing-start wheelspin is split front/rear; rear slip alone won't dominate as on the RWD coupe. AWD hooks up hard on dry pavement but can light up both ends on loose or damp surfaces.
- **Launch traction loss:** controllable but prolonged if diffs are locked — high sustained slip possible with AWD torque split, unlike the brief 1–2 second bark of the light roadster. Throttle modulation keeps the launch clean (per m3-burnout.md: peak rear slip fell from 3.04 at full trigger to 0.465 with modulation).
- **Momentum:** significant mass (1,500 kg) means strong momentum through corners but slower direction changes; AWD pulls the car out of corners aggressively once the steering is straight.
- **Braking:** heavier car, longer stopping distance than the coupe's 34–38 m target; brake bias forward (front-heavy) aids stability under braking.

## Interior notes for first-person cam

Roadmap (`docs/roadmap.md`, "Interiors + first-person camera") flags future car models with interior (dash, wheel, seats) for first-person cam. Rally-sedan interior character:

- **Seating position:** upright, commanding, legs less extended than a sports car — higher hip point (~0.45 m above seat), good for rally sightlines but less low-slung sports-car feel.
- **Steering wheel:** medium diameter (~15 in), thicker rim, airbag — less communicative than the roadster's small wheel; more wheel angle per degree of turn.
- **Dash:** gauge cluster with central tach, boost gauge prominent (turbo), practical ergonomics, more switches and storage than a pure sports car.
- **Pedals:** spaced for street use, not optimized for heel-toe; manual shifter (5/6-speed) with long throw between seats.
- **Visibility:** tall greenhouse, large side glass, but thick A-pillars and a tall hood edge reduce forward edge-reading precision vs a low sports car.
- **Footwell:** wider, transmission tunnel present but less intrusive than mid/rear-engine layouts; driver centered-ish in LHD.
- **First-person feel:** utilitarian, cocooned, "rally cockpit" — more structure between driver and outside; suits a road where pace notes and momentum matter more than precise placement.

## Open questions

- None blocking this spec. Values to be validated against `handling-spec.md` acceptance tests when the archetype is prototyped.
