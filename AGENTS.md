# East Bay Backroads — agent instructions

3D touge driving game from real Bay Area road data. Owner: James (CS student, Sonoma State).
This file is human-curated. Agents: follow it; suggest edits, don't rewrite it unasked.

## Stack
- Game: Godot 4.x, GDScript (not C# unless James says so). Project in `game/`.
- Pipeline: Python 3 in `tools/`. Data in `data/` (raw downloads in `data/raw/`, gitignored if large).
- Map data: OpenStreetMap via Overpass API. Elevation: SRTM/USGS DEM.
- Attribution required: "© OpenStreetMap contributors" wherever OSM data ships.

## Layout
- `game/scenes/`, `game/scripts/`, `game/assets/` — Godot project.
- `tools/` — fetch/elevate/build scripts. Each script: CLI args, `--help`, no hardcoded paths.
- `docs/` — specs and decisions. One spec file per feature before building it.

## Conventions
- GDScript: snake_case functions/vars, PascalCase nodes/classes, typed where practical.
- Python: type hints, `pathlib`, no global state, functions over classes unless state demands it.
- Coordinates: work in meters, local origin per road (store origin lat/lon in road metadata JSON).
- Generated meshes/data are build artifacts — regenerate, don't hand-edit.

## Rules
- Never commit secrets, API keys, or large raw DEM/OSM dumps.
- Ask before adding dependencies (pip packages, Godot addons).
- Small commits, one concern each. Branch for prototypes; main stays runnable.
- "Done" means verified: pipeline scripts run on a real road segment and print sanity
  numbers (length, elevation range, point count); game changes run in Godot headless
  or with a screenshot. Show the output.
- Tests: pipeline math (projection, smoothing, ribbon generation) gets unit tests in
  `tools/tests/`. Agents don't grade their own homework — tests are written from the spec.

## Acceptance (arcade reverse + roadside)

- Arcade reverse: holding the brake at rest engages reverse gear (HUD shows "R");
  throttle then drives backward. Releasing the brake disengages reverse immediately,
  and throttle then drives forward. Verified by `game/tests/test_reverse.gd` —
  simulated inputs, fixed 120 Hz, spawn-area only, <60 s in the foreground, no
  full-route test as a gate.
- Roadside: only Oak and Grass/Brush instance types are placed; every vertical
  marker/post type (Fence, Support) is removed, keeping grass and oaks. Verified by
  `game/tests/test_roadside.gd` (instance counts plus corridor clearance).
- Evidence: screenshots plus test output are required before done
  (`docs/art/shots/acceptance-reverse-hud.png`, `docs/art/shots/acceptance-roadside-closeup.png`).

## Current milestone
M1: One road end-to-end. Fetch Carquinez Scenic Drive + McEwen Road centerline (Crockett → Port Costa → Franklin Canyon, ~7 mi) → elevation profile →
road ribbon mesh in Godot → drive it with a placeholder car.
Spec: `docs/m1-one-road.md` (write before coding).

## Agent roles (one writer per repo)
- Claude Code and Codex: production implementation inside this repo, with one
  writer per branch. Plan mode first, tests from
  spec before code, manual approval of edits, small commits, sanity numbers
  printed and verified before "done".
- ChatGPT/Astra: design + visual partner only when not acting as Codex. Produces options (concept
  frames, palettes, design tradeoffs) in docs/art-bible.md format. Does not
  write production code for this repo. Picks land in docs/ as specs.
- Copilot: in-editor autocomplete for hand edits.
- CC (Muse): life ops, verification, memory, repo docs/scaffolding.
- Handoff rule: decisions and artifacts travel between tools via docs/;
  direct code writes do not. Attach context files, don't describe them.
