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

Keep 50 ms tire relaxation. F3 still uses provisional wheel torque. Repeat with gears and boost, then check whether a driver can feel the need to lift on a controller.

## Still open

Decide whether the first formal mode needs a timer, personal bests or a ghost, how much HUD it needs, and which assists feel right after driving. A fixed run length and a progression system are uncommitted.

Keep traffic, police, multiplayer, story, damage, a garage economy and continuous day/night or weather changes outside the proof of concept.

## Coordinator queue / known issues (CC, Dec 29)
- Queue: brake+controller -> FPS profile/fix (target 60) -> M3 handling slices -> style slices (docs/style-spec.md).
- FPS <30 since full road; profile before optimizing, foliage fade + shadow cap likely.
- Verify road coverage everywhere + off-road height-follow on full-segment drive.
- docs/STATUS.md on main is superseded by this root STATUS.md; delete on merge.
