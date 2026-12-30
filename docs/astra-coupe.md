# Astra coupe integration

Use the orange-red procedural mesh from Coupe-Godot.zip and match docs/art/refsheets/coupe-reference-sheet-01.jpg. Place the wheel centers at ±0.74 m across, ±1.26 m longitudinally and 0.315 m above the sampled surface. Account for the controller's −Z forward axis and road height offset. Animate the front pair from road steering and roll all four by signed travel divided by radius. Keep camera and motion independent of the visual transform.

Verify the same M1 route with keyboard inputs before and after the change. Check rest contact, front-only steer, reverse, wheel spin and the chase view on McEwen.

## Reproducing the verification

Use the README route bounds and endpoints. Pass `--out data/m1_centerline.geojson` to fetch_road.py so its output matches the default input to elevate.py. Follow the remaining build and import steps. The expected length for these endpoints is 7.3 km per docs/m1-one-road.md.

From the repository root, run the following commands.

```sh
godot --headless --path game --script ../tools/tests/drive_smoke.gd
godot --headless --path game --fixed-fps 60 --script ../tools/tests/coupe_drive.gd
godot --path game --fixed-fps 60 --script ../tools/tests/coupe_drive.gd
```

The last command needs a display. It saves user://McEwen.png and prints the resolved path. Keep Godot focused and leave the keyboard alone during the run. The test uses W/S/A/D and V for explicit reverse with the M3 controller and makes a multi-point turn at the sharpest junction. It checks sampled heights every ten ticks, wheel travel every tick, and prints a hash of the car and camera trace. Append `-- --baseline` to record the controller trace without the wheel checks. Use the same M3 controller and generated assets on both runs.

Wheel contact is relative to the controller's road and terrain sampler. Terrain triangles can cover parts of the ribbon independently of the car. The visual wheel offsets do not change collision or steering physics.
