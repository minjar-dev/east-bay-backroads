# East Bay Backroads — design status

The proof of concept is one polished solo drive from Crockett through Port Costa toward Franklin Canyon. A first-time player should enjoy cruising beside the Strait. An experienced player should reach the end and immediately want another shot at a McEwen corner.

## Current direction

| Area | Decision | Where to look |
| --- | --- | --- |
| Scope | One real route, one fictional late-’90s turbo AWD coupe, chase view, quick restart. Prioritize a beautiful drive and steady 60 fps on James’s machine. | [Game design](docs/game-design.md) |
| Look | California Gold is the prototype default. Cel shading is the current working style. Last Light is the dusk showcase, with Marine Layer as the fog variant. | [Visual philosophy and frames](docs/visual-direction.md) |
| Feel | Quick steering, real momentum and enough power to overwhelm grip. The driver can feel a slide coming, catch it or deliberately hold it. | [Driving philosophy and playtests](docs/driving-feel.md) |

## What would convince us

- Drive the same uphill exit three times. A cautious exit costs speed, a smooth squeeze gives the best clean exit, and early full throttle demands a correction.
- In both sun and dusk, read the edge, crest and next bend from the chase camera. Check frame pacing through the whole drive.
- Spend half an hour driving without objectives. Can the driver explain a mistake, try a different line and reproduce the improvement?

The [art bible](docs/art-bible.md) holds the palette values and the [handling spec](docs/handling-spec.md) holds provisional tuning values.

## McEwen handling check · Dec 29

The [three-exit test](docs/m3-three-exit.md) passed twice each at 30, 60 and 120 FPS. At the same gate, cautious reached 57.04 mph and smooth reached 60.11 mph. Early full throttle reached 64.23 mph but put a wheel on the shoulder for 17 ticks. A 0.708 s lift kept the exit clean at 58.39 mph.

The [powertrain check](docs/m3-powertrain.md) repeats these exits with gears and boost and keeps 50 ms tire relaxation. A controller playtest is still needed to judge when the driver can feel the need to lift.

## Still open

Decide whether the first formal mode needs a timer, personal bests or a ghost, how much HUD it needs, and which assists feel right after driving. A fixed run length and a progression system are uncommitted.

Keep traffic, police, multiplayer, story, damage, a garage economy and continuous day/night or weather changes outside the proof of concept.

## Coordinator queue and known issues

### Ready for CC/James review · Dec 30

**`m3/make-it-obvious`** branches from `071b583`. Normal launch starts on the first long straight in **CHASSIS · GOLD**. F3 restarts arcade and switches back to chassis. F4 changes palette live. Space brakes in both modes. The coupe uses 4 px ink and roadside objects use 2.5 px, fading over 120–300 m. See the [matched chase views, handling audit and verification](docs/m3-make-it-obvious.md).

First draw took 5.23–6.08 s including 59–60 ms for collision. Worst fixed McEwen P95 was 12.97 ms against 16.67 ms on the T500. All 122 Python tests, 22 headless Godot runs, GPU launch and both ink checks passed. Smooth stayed fastest on pavement at 60.11 mph. Early power still cost 17 shoulder ticks.

James should drive the default chassis before tuning. Keep follow-up branches behind the CC/James merge gate and rebase them after this lands.

**Merged Dec 29, 2026** in `fec5bb0` from `m3/chassis`. Main now includes
the [chassis](docs/m3-chassis.md), [tires and steering](docs/m3-tires.md),
[braking and controller input](docs/m3-input.md), design docs and a single
directional shadow map. The [McEwen benchmark](docs/m3-performance.md)
recorded **10.35 ms P95** and **10.48 ms** on repeat at 1280×720 on the
NVIDIA T500. Both runs met the 16.67 ms target in a fixed F3 view.
Frame pacing over the full drive still needs a check.

### Completed queue

- **docs/polish** — Done. Updated the [README](README.md) and [coupe notes](docs/astra-coupe.md). Merged into main in `09d99a1`.
- **m3/tuning** — Done. Recorded the [three McEwen exits](docs/m3-three-exit.md) against the [handling ranges](docs/handling-spec.md). Merged into main in `f70d4a4`.
- **style/outlines** — Merged in `071b583`. Added car and roadside outlines and indigo cel shadows. Checked California Gold and Last Light chase views against the [dusk concept](docs/art/concepts/carquinez/mcewen-anime-cel-dusk-01.jpg).

### Style S1 review — Dec 29
- [Original ink and colored shadows](docs/style-spec.md#s1-review--dec-29-2026) established the baseline for the Dec 30 comparisons.
- McEwen fixed F3 worst P95 was 6.38 ms against 16.67 ms. Both GPU checks, eight headless Godot tests and 122 Python tests passed. Whole-drive pacing remains open.
- Next style slice is the Last Light sky and sun match.

### Open checks

- Drive the full segment. Check for terrain covering the road, height changes off the shoulder and shadow detail in motion.
- Follow the [physical controller checks](docs/m3-input.md) from Port Costa onto McEwen. Capture intermediate HUD readings, braking to a stop and explicit reverse.
