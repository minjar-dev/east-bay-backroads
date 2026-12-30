extends SceneTree

# Freeze the benchmark camera and check both F4 transitions.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://scenes/main.tscn").instantiate()
	world.set("start_arcade", true)
	root.add_child(world)
	var arcade := world.get_node("car")
	var a: Vector3 = arcade.centerline[350]
	var b: Vector3 = arcade.centerline[351]
	arcade.transform = Transform3D(Basis.looking_at(b - a), a + Vector3.UP * 0.5)
	world._start_chassis()
	var car := world.get_node("car") as RigidBody3D
	car.freeze = true
	car.reset_physics_interpolation()
	var camera := root.get_camera_3d()
	print("Chase ", camera.global_transform, " FOV ", camera.fov)
	var pose := camera.global_transform
	var first: Image
	for index in 3:
		if index > 0:
			var key := InputEventKey.new()
			key.keycode = KEY_F4
			key.pressed = true
			Input.parse_input_event(key)
			await process_frame
			key.pressed = false
			Input.parse_input_event(key)
		for i in 12:
			await RenderingServer.frame_post_draw
		var name := "last-light" if world.last_light else "gold"
		if index == 2:
			name += "-return"
		var shot := root.get_texture().get_image()
		print("F4 capture ", name)
		if camera.global_transform != pose or shot.save_png("res://../chase-%s.png" % name) != OK:
			quit(1)
			return
		if index == 0:
			first = shot
		elif (shot.get_data() == first.get_data()) != (index == 2):
			push_error("Expected a changed view then an identical return")
			quit(1)
			return
	quit()
