# East Bay Backroads

![Chase view of the orange coupe approaching a bend through golden hills and oak trees](docs/art/shots/carquinez/carquinez-m2-coupe-hero-01.jpg)

Drive a late-’90s coupe from Crockett to Port Costa on Carquinez Scenic Drive,
then climb McEwen Road toward Franklin Canyon. This single-player Godot
prototype follows 7.3 km of real East Bay roads. OpenStreetMap supplies the
bends, SRTM elevation data supplies the hills, and the **California Gold**
palette gives the oak shadows and dry grass their late-afternoon color.

## Run the game

Use PowerShell from the repository root with **Python 3** and **Godot 4.5.1**
on your PATH as `python` and `godot`. The Python tools use the standard library.

### First drive

Download the route and elevation data. Skip this block if you already have
`data/m1_elevated.geojson` and `data/dem/N38W123.hgt`.

```powershell
python tools/fetch_road.py `
  --bbox "38.01,-122.22,38.06,-122.17" `
  --start "38.05159,-122.20868" --end "38.01437,-122.17788" `
  --names "Carquinez Scenic Drive,McEwen Road" `
  --out data/m1_centerline.geojson
python tools/elevate.py
```

Expect about **7.3 km** for [these endpoints](docs/m1-one-road.md).
The fetch script still compares the result with an older 11 km estimate,
so a 7.3 km route triggers a warning.

Build the road and terrain, then import both meshes into Godot.

```powershell
Copy-Item data/m1_elevated.geojson game/assets/
python tools/build_road.py --out game/assets/m1_road.gltf
python tools/build_terrain.py --road-meta game/assets/m1_road.meta.json `
  --out game/assets/m1_terrain.gltf
godot --headless --path game --import
```

### Launch

Once the assets are imported, this is the only command you need for each drive.

```powershell
godot --path game
```

Choose a car with the arrow keys or D-pad. Press **Enter** or **A** to
drive. **Esc** or **Start** opens the car selector during a run. **F6** cycles
cars directly. Hold **S**, **Space**, or **LT** through a stop to engage reverse.
The HUD shows **R** while reversing.

For the **Last Light** dusk preset, run `godot --path game -- --last-light`.
Press F4 to change the sky live in either drive mode. Launch without
the flag to return to California Gold. [Compare the chase view with the concept](docs/style-spec.md#s2-review--dec-30-2026).

## Controls

| Action | Keyboard | Xbox | PlayStation |
| --- | --- | --- | --- |
| Steer | A / D | Left stick | Left stick |
| Accelerate | W or Shift + W for 45% | RT | R2 |
| Brake | S or Space | LT | L2 |
| Handbrake | Ctrl | A | Cross |
| Reverse | Hold V | Hold X | Hold Square |

To back up, brake to a stop, release the brake, then hold reverse.
The HUD shows the applied throttle, brake and steering percentages.
Positive steering means left.

You start in **Chassis · Gold** on the first long straight. **R** resets
the chassis to its starting pose and **T** spins the wheels.

- **F3** restarts in arcade at the route origin. Press it again to enter
  the AWD chassis at driving speed, or on the first straight if still at
  the origin. The handbrake acts on the rear wheels in chassis mode and
  slows the whole car in arcade.
- **F4** switches between California Gold and Last Light as you drive.
  Your palette carries over when you switch cars.

For a different start, run `godot --path game -- --arcade` or
`godot --path game -- --last-light`. Combine either drive flag
(`--chassis` or `--arcade`) with `--last-light` for dusk.

The chassis starts in automatic. Press **M** or **D-pad up** to switch to sequential
manual. Shift down/up with **Q/E** or the **left/right bumpers**. The HUD
shows gear, RPM, boost and ABS status. See the [powertrain checks](docs/m3-powertrain.md)
for acceleration, braking and the McEwen exits.

## Checks

Run the offline Python tests from the repository root. After importing the
assets, run the Godot smoke test to check the meshes, camera and acceleration.

```powershell
python -m unittest discover -s tools/tests
godot --headless --path game --fixed-fps 60 --script tests/test_launch.gd
godot --headless --path game --fixed-fps 60 --script tests/test_car_select.gd
godot --headless --path game --script ../tools/tests/drive_smoke.gd
```

## Documentation

| Topic | Guides and specs |
| --- | --- |
| Project | [Status and queue](STATUS.md) · [Game design](docs/game-design.md) |
| Route | [Road pipeline](docs/m1-one-road.md) · [Terrain clearance](docs/m2-3b.md) · [Roadside placement](docs/m2-4.md) · [Roadside detail](docs/m2-4b.md) |
| Vehicle | [Coupe](docs/astra-coupe.md) · [Driving feel](docs/driving-feel.md) · [Handling targets](docs/handling-spec.md) · [Car archetypes and captures](docs/car-archetypes.md) |
| Physics and tests | [Chassis](docs/m3-chassis.md) · [Tires and steering](docs/m3-tires.md) · [Inputs](docs/m3-input.md) · [Frame time](docs/m3-performance.md) |
| Art | [Visual direction](docs/visual-direction.md) · [Art bible](docs/art-bible.md) · [Cel style](docs/style-spec.md) · [Asset workflow](docs/art/workflow.md) |

<details>
<summary>Other roads on the wishlist</summary>

- Redwood Road (Oakland / Castro Valley)
- Grizzly Peak Blvd (Berkeley / Oakland hills)
- Mines Road (Livermore to Mt. Hamilton)
- Calaveras Road (Milpitas / Sunol)
- Palomares Road (Castro Valley / Sunol)
- Skyline Blvd (Oakland)
- Norris Canyon / Crow Canyon (San Ramon / Castro Valley)

</details>

Road data © OpenStreetMap contributors, ODbL. Elevation data from SRTM.
