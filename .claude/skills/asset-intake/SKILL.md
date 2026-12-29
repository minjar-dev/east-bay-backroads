---
name: asset-intake
description: Intake a concept frame, texture, or 3D asset into the repo. Use whenever an Astra/Firefly concept, generated model, or downloaded asset is picked for the game.
---

# Asset intake

An asset is not in the game because a file exists. It is in when it is
picked, named, provenance-logged, cleaned, and verified against
`docs/art-bible.md`.

## Rules
1. Picks only. Rejected generations stay out of the repo. James picks;
   agents produce options.
2. One writer per repo still applies: Astra/Firefly produce artifacts,
   Claude Code / CC file and integrate them via `docs/`.
3. Provenance sidecar for every picked asset: same basename, `.md`
   extension, recording tool, date, prompt (verbatim), source/license,
   and what was changed in cleanup. No sidecar = not intaken.
4. Naming: lowercase-hyphen, road-scoped where relevant:
   `carquinez-golden-hour-concept-01.png`,
   `port-costa-storefront-hero.glb`,
   `asphalt-worn-albedo.png`. No `final-v2-real.png`.
5. Placement:
   - Concept frames -> `docs/art/concepts/<road>/`
   - Reference photos -> `docs/art/refs/<road>/`
   - Reference sheets -> `docs/art/refsheets/`
   - Textures/materials -> `game/assets/materials/`
   - Hero models -> `game/assets/models/`
   - Screenshots for definition-of-done -> `docs/art/shots/<road>/`
6. Repeated environment is never generated per-instance: trees, brush,
   signs, poles, guardrails are instanced/procedural (art bible).
   Generated 3D is for hand-placed hero props only.
7. No generated text or signage lettering; lettering is added in-engine
   or in a vector tool where it can be spelled correctly.

## Intake checks by type
- Concept frame: matches a picked direction; palette swatches extracted
  (hex) into the sidecar; time-of-day preset named.
- Texture/PBR set: tileable with no visible seams at 2x2 repeat;
  albedo/normal/roughness present or absence noted; resolution and
  license recorded (Poly Haven / ambientCG / Firefly).
- 3D model: decimated to a stated triangle budget, UVs present, scale
  verified in meters against a known reference, origin at ground
  contact, exported glTF (.glb) for Godot, screenshot in-engine next
  to the concept frame it came from.
- UI/icon: generated/exported at 4x, downscaled, transparent PNG or
  vector source kept.

## Licensing notes to record
- Firefly: Adobe's commercially-oriented generation; keep the prompt
  sidecar as the provenance record.
- OSM road data: ODbL — attribution required, share-alike on the
  database. SRTM elevation: public domain.
- Downloaded assets: record the exact license, not "free".

## Done report
State: file path, sidecar path, checks passed with numbers (triangles,
texture size, palette hexes), and the screenshot path if in-engine.
If a check fails, the asset stays out and the failure is reported —
do not quietly fix the art bible to match a bad asset.
