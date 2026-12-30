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
S3: [Outlined drift smoke, tire marks and speed-line FOV](style-drift-fx.md) with chase frames and P95 results.
S4: Halftone accent shader for sky/shadow transition (optional, perf-gated).

## Definition of done per slice
Chase-cam screenshot vs mcewen-anime-cel-dusk-01.jpg, FPS reported, no regression below 60 target.

## S1 review — Dec 29, 2026

[California Gold](art/shots/carquinez/style-gold.png) and
[Last Light](art/shots/carquinez/style-last-light.png) show the arcade chase camera
at McEwen point 350. Compare the [dusk concept](art/concepts/carquinez/mcewen-anime-cel-dusk-01.jpg).
The ink separates the roof from the stripes and traces the oak clusters. The
terrain stays unlined. Dusk has a warm horizon and indigo pavement shadows,
but the hills are cooler and the sky simpler than the concept. The car keeps
its existing fixed lighting. Sky bands and sun direction remain for S2.

Run the GPU check from the repository root with the generated M1 assets.
Append `-- --last-light` to either command for the dusk preview.

    godot --path game --disable-vsync --resolution 1280x720 -s tests/capture_style.gd
    godot --path game --disable-vsync --resolution 1280x720 -s ../tools/tests/profile_mcewen.gd

Against the same frame with each ink pass disabled, the GPU check counted
1,053 darkened coupe pixels in both views and 7,152 / 7,258 roadside pixels
(Gold / dusk). Facing the sun away gave road samples #271744 / #17075D.

[Fixed F3 benchmark](m3-performance.md), Godot 4.5.1 Compatibility, NVIDIA T500
621.47, 100 m shadows. Each run used 45 warmup frames and 600 timed frames.

| View | Median ms | P95 ms | Repeat P95 ms | Initial draws |
| --- | ---: | ---: | ---: | ---: |
| Gold at 2c93759 | 4.03 | 5.44 | 5.50 | 83 |
| Gold S1 | 4.71 | 6.28 | 6.38 | 131 |
| Last Light S1 | 4.79 | 6.30 | 6.24 | 131 |

The extra pass costs 48 draws in this view. Check brush shimmer and frame
pacing on a full drive separately. Route data © OpenStreetMap contributors.
