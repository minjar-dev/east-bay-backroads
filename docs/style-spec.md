# Style spec — anime/cartoon cel hybrid (Dec 29, 2026)
Direction by James + Chat/Astra. Concept frames: docs/art/concepts/carquinez/mcewen-anime-cel-dusk-0{1,2,3}.jpg
Inspiration: NFS Unbound cartoon effects language, applied everywhere (world, car, effects), not car-only.
NOTE: concept frames show real badges/models — reference only. Shipping cars fictional.

## Pillars
1. Bold ink outlines on hero objects (car, trees, guardrail), thinner/absent on terrain masses.
2. Banded cel shading (2-3 bands) + saturated palette; shadows are colored (purple/indigo), never grey/black.
3. Graphic effects: cartoon drift smoke (billowing outlined puffs), speed lines, halftone/screentone accents in sky/shadow transitions, stylized tire marks.
4. Painterly sky: banded gradient + graphic clouds, preset-driven (California Gold default, Last Light dusk = anime frames, Marine Layer fog).
5. Foliage as graphic shapes: oak canopies = clustered flat forms with ink edge, golden-hour rim.

## Implementation slices (after input/perf)
S1: Outline pass (inverted hull or postprocess edge) on car + scatter; colored shadow tint in cel shader.
S2: Last Light preset match to anime frames (sky bands, fog color, sun angle) + screenshot vs concept.
S3: Drift smoke particles (outlined puff sprites), tire marks, speed-line FOV effect at high speed.
S4: Halftone accent shader for sky/shadow transition (optional, perf-gated).

## Definition of done per slice
Chase-cam screenshot vs mcewen-anime-cel-dusk-01.jpg, FPS reported, no regression below 60 target.
