extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var scene := preload("res://scenes/main.tscn")
	var points := OS.get_cmdline_user_args()
	var study := ""
	if not points.is_empty() and points[0] in ["4b-before", "4b-after"]:
		study = points[0]
		points.remove_at(0)
	for enabled in ([false, true] if study.is_empty() else [true]):
		var world := scene.instantiate()
		world.set("show_roadside", enabled)
		world.start_arcade = true
		root.add_child(world)
		var car := world.get_node("car") as CharacterBody3D
		car.set_physics_process(false)
		var path: Array[Vector3] = car.centerline
		for arg in points:
			var i := arg.to_int()
			var heading := path[i+1] - path[i]
			car.position = path[i] + Vector3.UP * 0.5
			car.rotation.y = atan2(-heading.x, -heading.z)
			car._update_visuals()
			for j in 30:
				await RenderingServer.frame_post_draw
			var start := Time.get_ticks_usec()
			var calls := 0
			for j in 120:
				await RenderingServer.frame_post_draw
				calls += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			var fps := 120000000.0 / (Time.get_ticks_usec() - start)
			var label := "%s-%s" % [arg, "after" if enabled else "before"]
			var img := root.get_texture().get_image()
			var prefix := "m2-4-" if study.is_empty() else "m2-4b-"
			if not study.is_empty():
				label = arg + study.trim_prefix("4b")
			print("%s %s %.1f FPS %.1f calls" % [label, img.get_size(), fps, calls / 120.0])
			if img.save_jpg("res://../docs/art/shots/carquinez/%s%s.jpg" % [prefix, label], 0.96) != OK:
				quit(1)
				return
		world.free()
	quit()
