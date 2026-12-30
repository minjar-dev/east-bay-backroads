extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://scenes/main.tscn").instantiate()
	world.start_arcade = true
	root.add_child(world)
	var arcade = world.get_node("car")
	# McEwen starts at vertex 323 on the 462-point M1 route.
	var a: Vector3 = arcade.centerline[350]
	var b: Vector3 = arcade.centerline[351]
	arcade.transform = Transform3D(Basis.looking_at(b-a),a+Vector3.UP*.5)
	world._start_chassis()
	var car = world.get_node("car")
	var camera := root.get_camera_3d()
	camera.get_parent().set_physics_process(false)
	var sun = world.find_children("*","DirectionalLight3D",true,false)[0]
	print("Camera ",camera.global_transform," size ",root.size," shadows ",sun.directional_shadow_max_distance)
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport,true)
	var original: int = sun.directional_shadow_mode
	print("shadow mode ",original)
	for mode in ["full","terrain_cast_off","four_splits","no_shadows","no_terrain","no_roadside","no_physics","repeat"]:
		for part in world.get_node("terrain").find_children("*","MeshInstance3D",true,false):
			part.cast_shadow = 0 if mode == "terrain_cast_off" else 1
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if mode == "four_splits" else original
		sun.shadow_enabled = mode != "no_shadows"
		world.get_node("terrain").visible = mode != "no_terrain"
		world.get_node("Roadside").visible = mode != "no_roadside"
		PhysicsServer3D.set_active(mode != "no_physics")
		car.transform = Transform3D(Basis.looking_at(b-a),a+Vector3.UP*.62)
		car.reset_motion()
		for tick in 45:
			await process_frame
		var frames := PackedFloat64Array()
		var cpu := 0.
		var gpu := 0.
		var physics := 0.
		var last := Time.get_ticks_usec()
		var samples := 600 if mode in ["full","four_splits","repeat"] else 150
		for tick in samples:
			await process_frame
			var now := Time.get_ticks_usec()
			frames.append((now-last)/1000.)
			last = now
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
			physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000
		frames.sort()
		print("%s median %.2f p95 %.2f renderCPU %.2f GPU %.2f physics %.3f calls %d objects %d prim %d" % [
			mode,frames[samples >> 1],frames[ceili(.95*samples)-1],cpu/samples,gpu/samples,physics/samples,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
