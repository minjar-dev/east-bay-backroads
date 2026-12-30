extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	# This fixture exercises the original arcade controller and terrain sampler.
	var world := preload("res://scenes/main.tscn").instantiate()
	world.start_arcade = true
	root.add_child(world)
	current_scene = world
	for part in ["road", "terrain"]:
		var node := current_scene.get_node_or_null(part)
		if node == null or node.find_children("*", "MeshInstance3D", true, false).is_empty():
			push_error("Missing mesh for " + part)
			quit(1)
			return
	var car := current_scene.get_node("car") as CharacterBody3D
	var start := car.global_position
	for tick in 30:
		await physics_frame
	if start.distance_to(car.global_position) > 0.01:
		push_error("Car moved without input")
		quit(1)
		return
	var key := InputEventKey.new()
	key.keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	for tick in 60:
		await physics_frame
	key.pressed = false
	Input.parse_input_event(key)
	var distance := start.distance_to(car.global_position)
	print("Road and terrain loaded. Distance after 60 ticks = ", distance, " m")
	if distance < 1.0 or root.get_camera_3d() == null:
		quit(1)
		return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://drive-smoke.png")
		print(ProjectSettings.globalize_path("user://drive-smoke.png"))
	quit()
