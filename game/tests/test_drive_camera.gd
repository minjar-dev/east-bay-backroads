extends SceneTree

const PAD := 7
const OTHER_PAD := 6
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://scenes/main.tscn").instantiate()
	world.start_arcade = true
	world.show_roadside = false
	root.add_child(world)
	var camera = root.get_camera_3d()
	if not camera.has_method("view_name"):
		check(false, "The active camera must implement the view cycle")
		quit(1)
		return
	for driving_mode in ["Arcade", "Chassis"]:
		var car := world.get_node("car") as Node3D
		camera = root.get_camera_3d()
		check(camera.view_name() == "Chase", driving_mode + " starts in chase")
		if car is RigidBody3D:
			car.freeze = true
		var neutral: Transform3D = camera.global_transform
		key(KEY_C)
		await ticks(3)
		check(camera.view_name() == "Hood", driving_mode + " C selects hood")
		var model := car.get_node("car_mesh/Coachwork") as MeshInstance3D
		var hood: Transform3D = camera.global_transform
		var hood_local := model.to_local(hood.origin)
		check(hood_local.z > 0.9 and absf(hood_local.x) < 0.01, "Hood centered ahead of glass")
		check((camera.cull_mask & model.layers) != 0, "Hood can see the nose")
		key(KEY_C, true)
		await ticks(1)
		check(camera.view_name() == "Hood", "Echo cannot advance camera mode")
		key(KEY_C)
		await ticks(3)
		check(camera.view_name() == "Driver eye", "Driver eye follows hood")
		var eye_local := model.to_local(camera.global_position)
		check(eye_local.x > 0.25 and eye_local.z < 0.0 and eye_local.y > hood_local.y,
			"Driver eye is at a left-seat placeholder above and behind the hood mount")
		check((camera.cull_mask & model.layers) == 0, "Driver eye excludes the opaque exterior")
		key(KEY_C)
		await ticks(3)
		check(camera.view_name() == "Chase" and (camera.cull_mask & model.layers) != 0,
			"Chase restores the exterior")
		if driving_mode == "Arcade":
			check(camera.global_transform.is_equal_approx(neutral), "Mode cycle returns to exact chase")
			key(KEY_C)
			await ticks(2)
			key(KEY_F3)
			await ticks(3)

	var car := world.get_node("car") as RigidBody3D
	camera = root.get_camera_3d()
	camera.get_parent().set_physics_process(false)
	var chase: Transform3D = camera.global_transform
	var target := car.global_position + Vector3.UP * 0.35
	camera.advance(0.0, chase, target, PAD)
	button(OTHER_PAD, JOY_BUTTON_RIGHT_STICK)
	check(camera.view_name() == "Chase", "Other controller cannot cycle views")
	button(PAD, JOY_BUTTON_RIGHT_STICK)
	check(camera.view_name() == "Hood", "R3 advances from chase")
	button(PAD, JOY_BUTTON_RIGHT_STICK)
	check(camera.view_name() == "Driver eye", "R3 advances from hood")
	button(PAD, JOY_BUTTON_RIGHT_STICK)
	check(camera.view_name() == "Chase", "R3 returns to chase")

	axis(PAD, JOY_AXIS_LEFT_X, 1.0)
	axis(PAD, JOY_AXIS_RIGHT_X, 0.10)
	axis(PAD, JOY_AXIS_RIGHT_Y, 0.10)
	motion(Vector2(140, 30), 0)
	camera.advance(1.0 / 60.0, chase, target, PAD)
	check(camera.global_transform.is_equal_approx(chase), "Steering, stick drift and mouse hover do not orbit")
	axis(PAD, JOY_AXIS_LEFT_X, 0.0)
	axis(PAD, JOY_AXIS_RIGHT_Y, 0.0)
	axis(OTHER_PAD, JOY_AXIS_RIGHT_X, 1.0)
	camera.advance(0.10, chase, target, PAD)
	check(camera.global_transform.is_equal_approx(chase), "Other controller cannot orbit")
	axis(OTHER_PAD, JOY_AXIS_RIGHT_X, 0.0)

	var rate_reference := Transform3D.IDENTITY
	for hz in [30, 60, 120]:
		camera.center()
		axis(PAD, JOY_AXIS_RIGHT_X, 0.8)
		for tick in hz / 2:
			camera.advance(1.0 / hz, chase, target, PAD)
		var orbit: Transform3D = camera.global_transform
		check((orbit.origin - chase.origin).dot(chase.basis.x) < -1.0, "Right stick pans right")
		if hz == 30:
			rate_reference = orbit
		else:
			check(rate_reference.is_equal_approx(orbit), "Stick rotation is elapsed-time based")
		axis(PAD, JOY_AXIS_RIGHT_X, 0.0)
		for tick in floori(hz * 0.25):
			camera.advance(1.0 / hz, chase, target, PAD)
		check(camera.global_transform.is_equal_approx(orbit), "Release gives a short look hold")
		# Look holds for RETURN_DELAY (~1.05 s), then decays at RETURN_RATE (~2.67 /s).
		# Wait past the delay, then check the return is easing without a cut.
		for tick in floori(hz * 1.5):
			camera.advance(1.0 / hz, chase, target, PAD)
		var distance: float = camera.global_position.distance_to(chase.origin)
		check(distance > 0.05 and distance < orbit.origin.distance_to(chase.origin), "Return eases, without a cut")
		# Wait out the rest of the decay so it settles back to the chase pose.
		for tick in floori(hz * 2.5):
			camera.advance(1.0 / hz, chase, target, PAD)
		check(camera.global_transform.is_equal_approx(chase), "Return reaches the original chase pose")

	mouse_button(true)
	motion(Vector2(-140, 10000), MOUSE_BUTTON_MASK_RIGHT)
	camera.advance(0.0, chase, target, PAD)
	var dragged: Transform3D = camera.global_transform
	check((dragged.origin - chase.origin).dot(chase.basis.x) > 0.5, "Left mouse drag direction orbits left")
	check(dragged.origin.distance_to(target) > 3.0 and dragged.basis.y.dot(Vector3.UP) > 0.15,
		"Mouse pitch stays below the vertical pole")
	camera.advance(1.0, chase, target, PAD)
	check(camera.global_transform.is_equal_approx(dragged), "Holding right mouse button holds orbit")
	mouse_button(false)
	camera.advance(4.0, chase, target, PAD)
	check(camera.global_transform.is_equal_approx(chase), "Mouse release recenters chase")

	key(KEY_C)
	camera.advance(0.0, chase, target, PAD)
	var hood: Transform3D = camera.global_transform
	mouse_button(true)
	motion(Vector2(90, 0), MOUSE_BUTTON_MASK_RIGHT)
	camera.advance(0.0, chase, target, PAD)
	check(camera.global_position.is_equal_approx(hood.origin) and not camera.global_basis.is_equal_approx(hood.basis),
		"Hood pans without moving the mount")
	camera.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	camera.advance(4.0, chase, target, PAD)
	check(camera.global_transform.is_equal_approx(hood), "Focus loss releases drag and recenters the mount")
	mouse_button(false)
	mouse_button(true)
	motion(Vector2(110, 0), MOUSE_BUTTON_MASK_RIGHT)
	camera.advance(0.0, chase, target, PAD)
	key(KEY_R)
	var coachwork := car.get_node("car_mesh/Coachwork") as Node3D
	check(camera.view_name() == "Hood" and (-camera.global_basis.z).dot(coachwork.global_basis.z) > 0.99,
		"Chassis reset recenters the selected mount")
	mouse_button(false)
	world.free()
	print("Camera input and view failures: ", failures)
	quit(int(failures > 0))

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func ticks(count: int) -> void:
	for tick in count:
		await physics_frame

func key(code: Key, echo_press := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.echo = echo_press
	send(event)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	release.echo = false
	send(release)

func button(device: int, index: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = index
	event.pressed = true
	send(event)
	var release := event.duplicate() as InputEventJoypadButton
	release.pressed = false
	send(release)

func axis(device: int, index: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = index
	event.axis_value = value
	send(event)

func motion(relative: Vector2, mask: MouseButtonMask) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = relative
	event.screen_relative = relative
	event.button_mask = mask
	send(event)

func mouse_button(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	send(event)

func send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
