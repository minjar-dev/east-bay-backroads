# East Bay Backroads — STATUS
Updated: Dec 29, 2026 (by CC, coordinator). Every agent session: read AGENTS.md + this file first. Whoever finishes a task updates this file in the same commit.

## Where we are
- M1 COMPLETE: fetch (7.322 km, 462 pts) -> elevate (23-201.6 m) -> ribbon glTF -> drivable Godot scene.
- M2 essentially complete: California Gold lighting (default preset; Last Light showcase, Marine Layer fog), DEM terrain, road carving, cel shader, scatter oaks/brush, Astra coupe integrated (orange box dead).
- Style: cel-shaded, California Gold. Concept frames + palettes in docs/art/concepts/carquinez/; screenshots in docs/art/shots/carquinez/.
- Handling spec: docs/handling-spec.md (semi-realistic arcade, GTA V Sultan RS Classic reference). M3 in slices.

## Queue (in order)
1. Brake button + controller support (analog throttle/brake/steer per handling spec) + telemetry input %.
2. Performance: profile first (frame time breakdown, draw calls, shadow cost), fix top offender, target stable 60 fps. Foliage distance fade, shadow distance cap. No zone streaming yet.
3. M3 handling slice 1: rigid chassis + raycast suspension + load transfer. Slice 2: nonlinear tires/combined slip. Slice 3: engine/boost/AWD/braking. Tune vs acceptance tests.

## Known issues / unconfirmed
- FPS <30 since full road added.
- Road coverage everywhere + off-road height-follow: verify on full-segment drive.
- Branch m2/scatter-guardrails had uncommitted roadside work Dec 29 evening; confirm merged.
- Art bible north-star sentence: James to write.

## Rules
- One writer per repo/branch; Astra design/options, Codex/Claude Code implement, CC coordinates/verifies.
- Plan first, verify-step skill before done, report numbers/screenshots not vibes.
- Decisions from any chat get filed in docs/ — repo is shared memory.
