# Light Roadster — fictional archetype spec

**Branch:** `docs/car-specs` · **Status:** research / spec only · **Not in game**
**Inspiration:** classic Japanese two-seat roadster — Mazda Miata NA (NA6CE 1.6 L, 1989–1993; NA8C 1.8 L, 1994–1997)

> All real-vehicle figures below are sourced from published manufacturer/press specifications and secondary automotive references. This document is a design input only: no badges, names, or likenesses of real cars appear in the game. Values are starting points for tuning, not final numbers.

## Sourced real stats — Mazda Miata NA

| Parameter | NA6CE 1.6 L (1989–1993) | NA8C 1.8 L (1994–1997) | Source |
|---|---|---|---|
| Curb weight (US spec) | ~2,178 lb (~988 kg) | ~2,227–2,288 lb (~1,010–1,038 kg) | Mazda factory specs; Edmunds used-car specs |
| Power | 115 hp @ 6,500 rpm | 128–130 hp @ 6,500 rpm | Mazda press specs; Car & Driver road tests |
| Torque | 100 lb-ft @ 5,500 rpm | 110–114 lb-ft @ 5,000 rpm | Mazda press specs; Car & Driver road tests |
| Drivetrain | RWD, 5-speed manual | RWD, 5-speed manual | Mazda factory specs |
| Final drive | 4.30 | 4.10 (1.8) / 4.30 (early) | Mazda factory specs |
| Weight distribution | ~53 / 47 (F/R) | ~53 / 47 (F/R) | Mazda / press measurements |
| Wheelbase | 89.2 in (2,266 mm) | 89.2 in (2,266 mm) | Mazda factory specs |
| Track (F/R) | 56.7 / 57.3 in (1,440 / 1,455 mm) | 56.7 / 57.3 in (1,440 / 1,455 mm) | Mazda factory specs |
| Tire size | 185/60R14 | 185/60R14 / 195/55R15 | Mazda factory specs; tire sidewall data |
| Tire radius (loaded) | ~0.30 m (14 in wheel) | ~0.30–0.31 m | Derived from tire size |
| 0–60 mph | ~8.0–8.5 s | ~7.8–8.2 s | Car & Driver / Road & Track road tests |
| 60–0 braking | ~135–140 ft | ~130–135 ft | Car & Driver / Road & Track road tests |
| Lateral grip (skidpad) | ~0.80–0.85 g | ~0.82–0.88 g | Car & Driver / Road & Track road tests |
| Dimensions (L × W × H) | 155.3 × 65.0 × 48.8 in | 155.3 × 65.0 × 49.0 in | Mazda factory specs |

**Sources cited:** Mazda NA Miata factory specifications (press kit / owner's manual data), Edmunds used-car specification pages, Car and Driver and Road & Track road-test data (1989–1997 model years), tire sidewall size data. No single source provided every figure; where ranges are shown they reflect year/market variation across these sources.

## Translation to handling-spec parameters

Mapped to `docs/handling-spec.md` conventions (v0.1, filed Dec 29 2026) as starting values for a fictional light-roadster archetype. Units in SI per spec.

| Handling-spec parameter | Value | Basis |
|---|---|---|
| Mass | 1,000 kg | NA midpoint (~988–1,010 kg), rounded |
| Engine | 1.6 L inline-4, naturally aspirated | NA6CE |
| Power | 115 hp (~86 kW) @ 6,500 rpm | NA6CE |
| Torque | 100 lb-ft (~136 Nm) @ 5,500 rpm | NA6CE |
| Drivetrain | RWD, open diff | Miata NA |
| Weight distribution | 53 / 47 (F/R) | Sourced |
| Wheelbase | 2.27 m | 2,266 mm |
| Track | 1.44 m (F) / 1.46 m (R) | Sourced |
| CoM height | ~0.47 m | Low two-seat roadster, estimate |
| Tire radius | 0.30 m | 185/60R14 loaded radius |
| 0–60 mph target | 8.0–8.5 s | Sourced road tests |
| 60–0 braking target | ~36–39 m (~118–128 ft) | Sourced road tests |
| Lateral grip target | ~0.82–0.86 g dry | Sourced skidpad |
| Suspension frequency | ~1.6–1.9 Hz | Soft roadster tune (vs coupe 1.9/2.0 Hz) |
| Roll angle @ 1 g | ~5–7 deg | Soft suspension, light body |

**Translation notes:**
- The coupe benchmark in `handling-spec.md` is a 1,325 kg turbo AWD coupe (57/43 weight, 2.52 m wheelbase). The light roadster is ~325 kg lighter, 53/47 vs 57/43, shorter wheelbase, naturally aspirated, RWD — a distinctly different handling character: lighter, quicker to rotate, less momentum, easier to overwhelm grip but also easier to catch.
- Tire radius 0.30 m vs coupe 0.315 m; smaller wheels/tires on the roadster.
- Lateral grip target lower than the coupe's 0.95–1.10 g, consistent with smaller, narrower tires (185/60R14 vs the coupe's wider rubber).
- Suspension softer (lower frequency, more roll) than the coupe's 1.9/2.0 Hz.

## Burnout / launch character

From `docs/m3-burnout.md` (Dec 31): dry standing starts, longitudinal slip, screech/smoke/marks from powered tires.

- **Light weight + modest torque + RWD:** wheelspin is easy to induce at launch, especially on cool or damp pavement. Peak rear slip climbs quickly but the low mass means torque reaction is mild — spins are brief and recover naturally with throttle modulation, unlike a high-torque AWD car that can sustain high slip.
- **Launch traction loss:** brief, controllable. Full-throttle launch from a standstill produces a short bark of the rears (1–2 seconds), then hooks up as load transfers rearward. Modulating throttle (per m3-burnout.md findings: peak rear slip fell from 3.04 at full trigger to 0.465 with modulation) keeps the launch clean.
- **Momentum:** low mass means the car carries little speed through corners; the driver must maintain revs and use the gearbox actively. No low-end torque to lean on — the 1.6 L needs to be worked.
- **Braking:** light weight helps stopping distance, but the small tires and soft suspension mean dive is noticeable; braking points are earlier than the coupe's.

## Interior notes for first-person cam

Roadmap (`docs/roadmap.md`, "Interiors + first-person camera") flags future car models with interior (dash, wheel, seats) for first-person cam. Light-roadster interior character:

- **Seating position:** low, close to the floor, legs extended — Miata NA is known for a low, sports-car seating posture. First-person camera should sit low (~0.35 m above seat), close to the dash.
- **Steering wheel:** small-diameter (~14–15 in), thin rim, minimal dish — quick, communicative feel; large wheel angle for small inputs at low speed.
- **Dash:** minimalist, analog-gauge cluster (tach center, speedo right), small central vents, few switches. Low cowl = good forward visibility over the short bonnet.
- **Pedals:** close-set, heel-toe friendly; manual shifter short throw between seats.
- **Visibility:** low beltline, large glass area, short hood, minimal A-pillar intrusion — strong outward vision for placement on narrow roads.
- **Footwell:** narrow, transmission tunnel between seats — driver offset slightly toward passenger side in LHD cars (Miata NA LHD has the driver centered-ish but shifter/handbrake close).
- **First-person feel:** airy, exposed, "car as clothing" — minimal structure between driver and outside, which suits a touge road where placement and edge-reading matter.

## Open questions

- None blocking this spec. Values to be validated against `handling-spec.md` acceptance tests when the archetype is prototyped.
