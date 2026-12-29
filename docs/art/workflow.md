# Art workflow — concept to in-engine

Loop: concept pick -> reference sheet -> asset -> in-engine screenshot
-> compare against the concept frame (art bible definition of done).
If the screenshot doesn't match, decide whether the asset, the
lighting, or the concept was wrong, and update the doc that lied.

## Stage 1 — Concept (Astra direction, Firefly consistency)
- Astra/ChatGPT Work: mood frames, palette exploration, UI concepts.
  Iterate conversationally ("same frame, dusk instead of golden hour").
- Firefly: once a direction is picked, use style/structure reference
  from the pick to generate consistent variations — same road at dawn /
  midday / golden hour / dusk, same building style across Port Costa.
- Only picks enter `docs/art/concepts/`, each with a prompt sidecar.

## Stage 2 — Reference sheets (the bridge)
Concept art is not an asset. Before any 3D generation, turn picks into
front/side/top views (car), facades with dimensions (buildings), sign
designs, texture swatches. Firefly structure reference is good at
holding a sheet together. Sheets are what image-to-3D consumes.

## Stage 3 — Assets by type
- Terrain/road/scatter/guardrails: data-driven and procedural, per the
  art bible. Never hand-generated per instance.
- Textures: Poly Haven / ambientCG PBR first; Firefly for tileable
  fills; check seams before committing.
- Hero props/buildings: image-to-3D (Meshy/Tripo/Rodin) from reference
  sheets, then Blender cleanup — decimate, UVs, meters scale, glTF.
- Car: one quality model, iterated; not generated variants.
- Sky/light: Godot procedural sky + sun + fog; Poly Haven HDRI only if
  lighting consistency needs it.
- UI/icons: vector-clean, 4x export.

## Stage 4 — Verify
Screenshot in-engine at the default time of day, filed in
`docs/art/shots/<road>/`, compared side-by-side with the concept pick.
Run the `asset-intake` skill checks before calling any asset done.
