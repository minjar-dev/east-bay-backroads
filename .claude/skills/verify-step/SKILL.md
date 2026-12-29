---
name: verify-step
description: Verify a completed pipeline or implementation step before committing. Use at the end of any M1+ step, or whenever claiming a step is done.
---

# Verify step

A step is not done because code exists. It is done when every check below
passes with evidence. Report each check's actual numbers, not adjectives.

## Checks
1. Tests: run the full suite offline (`python -m unittest discover -s tools/tests`).
   Report count and result. New behavior must have tests written from the spec.
2. Sanity numbers: run the step live and print its numbers (length, point
   count, elevation min/max/climb, vertex/triangle counts as applicable).
   Compare against the spec's expectation. Off by >10% = investigate and
   report; do not silently accept or fabricate data to close the gap.
3. Segment audit (fetch steps): route must be ~100% named target roads.
   Print named vs unnamed km. Unnamed shortcuts = wrong route.
4. Spec reconciliation: if reality disagreed with the spec (length, tagging,
   endpoints), update the spec in the same session with a dated note on why.
   Never leave a known-wrong expectation for the next session.
5. Artifacts: regenerable outputs (data/*.geojson, DEM tiles, meshes) stay
   untracked. Only source, tests, and docs are committed.
6. Commit: small, single-concern, honest message including the verified
   numbers. Push. Report commit hash.
7. Handoff: state the next step and anything left unresolved, explicitly.

## Anti-patterns (seen Dec 28, 2026 — do not repeat)
- Accepting a length 23% off expectation without segment-level audit
- Trusting OSM tags for drivability (closed trail mapped as tertiary)
- Stitching fragments with invented geometry to hit an expected number
- Writing tests that mirror the implementation instead of the spec
