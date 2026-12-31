extends SceneTree

const SCENE := preload("res://scenes/main.tscn")
const WARMUP := 45
const SAMPLES := 600
const BUDGET_MS := 16.67
const SITES := {
	"port-costa-drop": 324,
	"crockett-start": 0,
	"carquinez-drop": 304,
}

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if root.size != Vector2i(1280, 720):
		push_error("Run the chase capture at 1280x720")
		quit(1)
		return
	var worst := 0.0
	for site: String in SITES:
		var world := SCENE.instantiate()
		world.start_arcade = true
		world.last_light = false
		root.add_child(world)
		var arcade = world.get_node("car")
		var station: int = SITES[site]
		var point: Vector3 = arcade.centerline[station]
		var ahead: Vector3 = arcade.centerline[station + 1]
		arcade.transform = Transform3D(Basis.looking_at(ahead - point), point + Vector3.UP * 0.5)
		world._start_chassis()
		var car := world.get_node("car") as RigidBody3D
		car.freeze = true
		car.reset_physics_interpolation()
		var camera := root.get_camera_3d()
		var pose := camera.global_transform
		for last_light in [false, true]:
			if last_light:
				var key := InputEventKey.new()
				key.keycode = KEY_F4
				key.pressed = true
				world._unhandled_key_input(key)
			var palette := "last-light" if last_light else "gold"
			var result := await measure()
			worst = maxf(worst, result.y)
			var file := "res://../docs/art/shots/carquinez/shoulder-v4-%s-%s.jpg" % [site, palette]
			var shot: Image
			if station == 0:
				shot = await capture_terminal(world, camera, point, ahead)
			else:
				shot = root.get_texture().get_image()
			if camera.global_transform != pose or shot.save_jpg(file, 0.96) != OK:
				push_error("Could not save matched shoulder view " + file)
				quit(1)
				return
			print("%s %s point %d, median %.2f ms, P95 %.2f ms" % [site, palette, station, result.x, result.y])
		world.free()
		await process_frame
	print("Worst P95 %.2f ms (budget %.2f ms)" % [worst, BUDGET_MS])
	quit(int(worst > BUDGET_MS))

# Profile view for the terminal cap. Timing stays on the fixed chase camera.
func capture_terminal(world: Node3D, chase: Camera3D, point: Vector3, ahead: Vector3) -> Image:
	var forward := (ahead - point).slide(Vector3.UP).normalized()
	var side := forward.cross(Vector3.UP)
	var inspection := Camera3D.new()
	world.add_child(inspection)
	var eye := point - forward * 10.0 + side * 12.0 + Vector3.UP * 5.0
	inspection.look_at_from_position(eye, point + forward * 4.0)
	inspection.make_current()
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	chase.make_current()
	inspection.queue_free()
	return shot

func measure() -> Vector2:
	for i in WARMUP:
		await RenderingServer.frame_post_draw
	var frames := PackedFloat64Array()
	var prev := Time.get_ticks_usec()
	for i in SAMPLES:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frames.append((now - prev) / 1000.0)
		prev = now
	frames.sort()
	return Vector2(frames[SAMPLES / 2], frames[ceili(SAMPLES * 0.95) - 1])
