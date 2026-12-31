extends SceneTree

const DriveCamera := preload("res://scripts/drive_camera.gd")
const SITE := 350
const WARMUP := 45
const SAMPLES := 600
const BUDGET_MS := 16.67

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if root.size != Vector2i(1280, 720):
		push_error("Run the camera capture at 1280x720")
		quit(1)
		return
	var world := preload("res://scenes/main.tscn").instantiate()
	world.start_arcade = true
	world.last_light = false
	root.add_child(world)
	var arcade = world.get_node("car")
	var point: Vector3 = arcade.centerline[SITE]
	var next: Vector3 = arcade.centerline[SITE + 1]
	arcade.transform = Transform3D(Basis.looking_at(next - point), point + Vector3.UP * 0.5)
	world._start_chassis()
	var car := world.get_node("car") as RigidBody3D
	car.freeze = true
	car.reset_physics_interpolation()
	var camera := root.get_camera_3d() as DriveCamera
	var chase := camera.global_transform
	var worst := 0.0
	for label: String in ["chase", "orbit", "hood", "driver-eye"]:
		match label:
			"orbit":
				drag(true)
			"hood":
				drag(false)
				cycle()
			"driver-eye":
				cycle()
		var result := await measure()
		var pose := camera.global_transform
		if (label == "orbit" and pose.origin.distance_to(chase.origin) < 2.0) \
				or (label == "hood" and camera.view_name() != "Hood") \
				or (label == "driver-eye" and camera.view_name() != "Driver eye"):
			push_error("Unexpected camera pose for " + label)
			quit(1)
			return
		var file := "res://../docs/art/shots/carquinez/camera-%s.jpg" % label
		if root.get_texture().get_image().save_jpg(file, 0.96) != OK:
			push_error("Could not save " + file)
			quit(1)
			return
		worst = maxf(worst, result.y)
		print("%s point %d, median %.2f ms, P95 %.2f ms, eye %s" % [
			label, SITE, result.x, result.y, car.to_local(pose.origin)])
	print("Worst P95 %.2f ms (budget %.2f ms)" % [worst, BUDGET_MS])
	quit(int(worst > BUDGET_MS))

func measure() -> Vector2:
	for warmup in WARMUP:
		await RenderingServer.frame_post_draw
	var times := PackedFloat64Array()
	var previous := Time.get_ticks_usec()
	for sample in SAMPLES:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now - previous) / 1000.0)
		previous = now
	times.sort()
	return Vector2(times[SAMPLES / 2], times[ceili(SAMPLES * 0.95) - 1])

func drag(pressed: bool) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_RIGHT
	button.pressed = pressed
	Input.parse_input_event(button)
	if pressed:
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
		motion.relative = Vector2(-190, 25)
		motion.screen_relative = motion.relative
		Input.parse_input_event(motion)
	Input.flush_buffered_events()

func cycle() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_C
	key.pressed = true
	Input.parse_input_event(key)
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
