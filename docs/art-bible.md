# Art Bible — East Bay Backroads

Status: skeleton (Dec 28, 2026). Fill sections with picked references, not
options. Every asset is verified against this doc; if the doc is wrong, fix
the doc first, then the asset.

## North star
One sentence: _[e.g. "Golden-hour touge on real East Bay roads — quiet,
beautiful, a little lonely."]_ James to write.

## Reference material
- Real photos of each road, shot by James where possible → `docs/art/refs/<road>/`
- Concept frames (Astra/ChatGPT) → `docs/art/concepts/` — only frames James
  picked; rejected options stay out of the repo
- Each road gets: 3-5 photos, 1 picked concept frame, palette swatches

## Palette & lighting
- Time-of-day presets (picked Dec 29, 2026, Astra lighting studies in docs/art/concepts/carquinez/):
  California Gold = default, Marine Layer = fog variant, Last Light = dusk variant
- Sky: Godot procedural sky + directional sun + fog; no skybox textures in M1-M3
- Palette per road: dominant terrain, road, vegetation, accent colors (hex)
- Carquinez palettes (Dec 29, 2026): California Gold grass #EBA347 road #503932 oak #38301A water #385562 sun #FFDB91;
  Marine Layer grass #928970 road #505B69 oak #293A32 water #A0ADBB fog #E2E3E7;
  Last Light grass #604054 road #302748 oak #100F21 sky #54478A glow #FF936E

## Environment construction (data-driven, not hand-placed)
- Terrain: DEM heightmap (SRTM now, USGS 10 m later), splatmap shader —
  grass/dirt/rock by slope + height
- Road: ribbon mesh from centerline; PBR asphalt (Poly Haven / ambientCG),
  procedural edge lines + center dashes in shader so markings work on every road
- Scatter: instanced trees/brush along corridor; one good model × 2000
- Guardrails: procedural from centerline where drop-off is steep
- Signs/poles: instanced, placed by rule (junctions, curves), not by hand

## Hero assets (hand-placed, quality over quantity)
- Car: one model, iterated; not generated variants
- Landmarks per road (e.g. Port Costa buildings): AI-generated 3D allowed
  (Meshy/Tripo/Rodin) with cleanup budget — decimate, UV, scale check
- No generated assets for repeated elements; no generated text/signage

## UI / HUD
- Style references: _[pick 2-3 games]_
- HUD elements: speed, gear/RPM, time, delta vs ghost, minimap? (decide in GDD)
- Typography: _[pick]_; color usage tied to palette

## Effects & audio (last, cheap, tuning-heavy)
- FOV kick + subtle speed lines at speed; tire smoke particles
- Engine audio layered by RPM; wind noise by speed; surface noise by material
- Audio is a first-class asset: touge lives on engine sound

## Definition of done for a level's visuals
- [ ] Matches picked concept frame at default time of day (screenshot compare)
- [ ] Road markings, guardrails, scatter present along full segment
- [ ] No placeholder gray; no untextured hero assets
- [ ] 60 fps on James's machine at target resolution
- [ ] Screenshot committed to `docs/art/shots/<road>/`
