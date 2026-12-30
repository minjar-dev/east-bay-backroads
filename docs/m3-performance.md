# McEwen frame budget

Target 16.67 ms at the 95th percentile for the fixed 1280×720 chassis view.
Keep 120 Hz physics and the current 100 m shadow range. Use one orthogonal
directional map to avoid repeatedly submitting the terrain for cascades.
Check nearby shadow detail when driving. Leave terrain, scenery and streaming unchanged.

Run from the repository root after building the M1 assets (© OpenStreetMap contributors).

		godot --path game --disable-vsync --resolution 1280x720 -s ../tools/tests/profile_mcewen.gd

Use the same GPU, open windows and camera for comparisons. The first and last
samples use the project setting. Compare four cascades against them in the same
process. The fixed view measures rendering under live simulation, not a full drive.
CPU render time can include driver waits and overlaps GPU time.

## NVIDIA T500 results

Compatibility renderer with VSync disabled, editor and original F3 window
open. Camera origin (1271.879, 151.401, -1927.585). After 45 warmup frames,
measure 600 frames per comparison. Counts are end-of-sample snapshots.

| Shadow maps | Median ms | P95 ms | CPU render ms | GPU ms | Physics ms | Calls | Primitives |
|---|---:|---:|---:|---:|---:|---:|---:|
| Four | 14.22 | 15.23 | 12.23 | 13.86 | 0.958 | 120 | 6,113,406 |
| One | 9.39 | 10.35 | 7.24 | 8.73 | 0.817 | 80 | 3,234,590 |
| One repeat | 9.48 | 10.48 | 7.27 | 8.80 | 0.801 | 80 | 3,234,598 |

With shadows disabled the median was 7.12 ms over 150 frames. Estimated
shadow cost fell from 7.10 to 2.27 ms. The initial four-map isolation run
measured 14.38 ms with everything enabled, 9.79 without terrain casting,
6.55 without terrain, 9.55 without roadside and 14.24 without physics.
These effects overlap. Scatter remained 39,968 brush, 1,534 oak, 786 fence
and 7 support instances.
