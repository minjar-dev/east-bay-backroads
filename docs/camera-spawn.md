# Launch chase camera

The first frame in both chassis and arcade mode should show the whole car from behind and above, aimed toward the car and road ahead. Keep the existing chase distances, heights, terrain clearance and field of view. Start interpolation from the settled spawn pose so it never blends in a temporary camera position. Apply the same startup path when F3 recreates either camera.

Check the active camera as soon as the main scene is ready and after switching modes. Capture the first rendered frame in the default mode with the silver roadster and inspect the framing.

## Grass startup

Build the roadside grass while the startup car can supply the route and terrain. Keep the same instances when F3 switches cars and use the viewport’s current camera for fading. Launch coverage checks that grass exists when the scene is ready and follows the active camera after switching modes. The three-exit test must also finish when it removes the startup car before beginning its runs.
