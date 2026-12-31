# Driving camera views

Chase is the default view in both chassis and arcade. Press C or click the
right stick (R3) to cycle Chase → Hood → Driver eye → Chase. Show the active
view and the cycle control in the HUD. Switching views clears any look offset.
An F3 vehicle swap starts in Chase. A chassis reset recenters the selected view.

Use the right stick or hold the right mouse button and drag to look around.
Chase orbits the existing chase target and mounted views turn from their fixed
positions. Right stick motion starts beyond a 0.18 radial dead zone and scales
with deflection and elapsed time. Mouse motion is relative and requires the
right button. The camera starts returning to center after about 1.05 seconds
without look input, with no jump on release, and settles over roughly three
seconds. Losing window focus releases mouse drag. The orbit limits vertical
travel and uses existing terrain data or colliders for camera clearance.

Hood shows the nose from just ahead of the windshield. Driver eye is a
left-seat placeholder with the coupe exterior excluded from that view. Camera
paths and render visibility are presentation only. The driving inputs, car
motion, collision setup and zero-input chase pose keep their existing behavior.

## Acceptance

- Send keyboard, controller and mouse events through Godot. Verify view cycle,
  echo handling, left/right direction, radial dead zone, unrelated input,
  mouse gating, release delay and smooth return at multiple update rates.
- Load the main scene in both driving modes. Check the view cycle, hood and
  driver-eye mount positions, exterior visibility and centering after look.
- Save four matched chase, orbit, hood and driver-eye screenshots at McEwen.
  Time each view on the T500 at 1280×720 Compatibility, VSync off, after
  45 warmup frames over 600 frames. P95 must fit within 16.67 ms.
- Run the Python and headless Godot suites and the 462-point arcade drive.

## McEwen captures and frame times

The four views share the same chassis position at point 350 in California
Gold. The orbit sample holds a mouse-drag offset through the timed frames.
The view rig uses the model’s road-plane frame. The hood mount is 1.04 m high
and 1.06 m forward of the axle midpoint. The placeholder driver eye is 0.33 m
left, 1.17 m high and 0.34 m behind the axle midpoint. Its shot uses an open
view from that position while the coupe awaits a modeled interior.

| View | Median | P95 | Screenshot |
| --- | ---: | ---: | --- |
| Chase | 4.69 ms | 5.84 ms | [Chase](art/shots/carquinez/camera-chase.jpg) |
| Orbit | 4.45 ms | 5.62 ms | [Orbit](art/shots/carquinez/camera-orbit.jpg) |
| Hood | 4.62 ms | 5.81 ms | [Hood](art/shots/carquinez/camera-hood.jpg) |
| Driver eye | 4.67 ms | 5.99 ms | [Driver eye](art/shots/carquinez/camera-driver-eye.jpg) |

Worst P95 was 5.99 ms against 16.67 ms. Godot 4.5.1 used the NVIDIA T500
with 0% GPU utilization at preflight, 1280×720 Compatibility and VSync off.
Each sample used 45 warmup and 600 timed frames. These are fixed-view times.

```powershell
godot --headless --path game --fixed-fps 120 --script tests/test_drive_camera.gd
godot --path game --disable-vsync --resolution 1280x720 --script tests/capture_drive_camera.gd
```

The offline route rebuild found 462 points and a 7.322 km plan length
(© OpenStreetMap contributors). The terrain build produced 353,082 vertices
and 703,752 triangles at elevations of −38.0 m to 273.9 m. The regenerated
terrain buffer matched the imported capture fixture byte for byte.

Input checks used Godot keyboard, mouse and controller events. The stick
look and return matched at 30, 60 and 120 updates per second. The checks cover
the dead zone, device filtering, button release, window focus, keyboard echo,
view resets and both drive modes. Physical-controller feel remains for a
hands-on drive.

All 122 offline Python tests and 24 headless Godot runs passed. The full
arcade replay finished at tick 52,228 with 2.236 m peak lateral error.
The combined car and chase-camera trace (`1028960014`) matched the
pre-camera run. Some Godot headless runs emitted the existing
`AudioStreamGeneratorPlayback` shutdown warning.
