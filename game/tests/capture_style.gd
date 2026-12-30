extends SceneTree

# GPU test at 1280x720. Compare identical views with and without the ink pass.
func _initialize() -> void:
	run.call_deferred()

func frame() -> Image:
	for i in 3:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func check_sky(shot: Image, dusk: bool) -> bool:
	# Clear gap between ridges above the bend at point 350, normalized to 720p.
	var warm := 0
	var violet := 0
	var cloud_rows := 0
	var band_edges := 0
	for y in range(4, 68):
		var coral := false
		var plum := false
		for x in range(360, 730):
			var c := shot.get_pixel(x * shot.get_width() / 1280, y * shot.get_height() / 720)
			# Count sharp steps between adjacent pinks, away from cloud silhouettes.
			if dusk and y > 4 and c.r > 0.85:
				var above := shot.get_pixel(x * shot.get_width() / 1280, (y-1) * shot.get_height() / 720)
				if above.r > 0.85 and above.b - c.b > 0.015 and c.g > above.g:
					band_edges += 1
			if c.r > 0.85 and c.r > c.b + 0.15:
				coral = true
				warm += 1
			elif c.b > c.g + 0.12 and c.r < 0.75 and c.b > 0.4:
				plum = true
				violet += 1
		if coral and plum:
			cloud_rows += 1
	print("Sky warm pixels ", warm, ", violet ", violet, ", mixed rows ", cloud_rows, ", band edges ", band_edges)
	if dusk:
		return warm > 1000 and violet > 300 and cloud_rows >= 4 and band_edges > 100
	return warm > 20000 and violet == 0 and shot.get_pixel(shot.get_width()/2, 5).g > 0.8

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Style capture requires a GPU window")
		quit(1)
		return
	var world := preload("res://scenes/main.tscn").instantiate()
	world.start_arcade = true
	root.add_child(world)
	var car := world.get_node("car") as CharacterBody3D
	car.set_physics_process(false)
	var path: Array[Vector3] = car.centerline
	var i := 350
	car.position = path[i] + Vector3.UP * 0.5
	car.rotation.y = atan2(path[i].x-path[i+1].x, path[i].z-path[i+1].z)
	car._update_visuals()
	var shot := await frame()
	var name := "last-light" if "--last-light" in OS.get_cmdline_user_args() else "gold"
	var file := ProjectSettings.globalize_path("res://../style-%s.png" % name)
	if shot.save_png(file) != OK:
		quit(1)
		return
	var failed := not check_sky(shot, name == "last-light")
	var sun := world.get_node("sun") as DirectionalLight3D
	var env: Environment = world.get_node("environment").environment
	if name == "last-light":
		failed = failed or not (-20 < sun.rotation_degrees.x and sun.rotation_degrees.x < 0)
		failed = failed or not env.fog_enabled or env.fog_light_color.b <= env.fog_light_color.g
	else:
		failed = failed or not is_equal_approx(sun.rotation_degrees.x, -28.0)
	for group in ["road", "terrain", "car", "Roadside"]:
		var materials: Array[Material] = []
		for part in world.get_node(group).find_children("*", "GeometryInstance3D", true, false):
			var mat: Material = part.material_override
			if mat and mat.next_pass and mat not in materials:
				materials.append(mat)
		if group in ["road", "terrain"]:
			failed = failed or not materials.is_empty()
			continue
		var passes := []
		for mat in materials:
			passes.append(mat.next_pass)
			mat.next_pass = null
		var plain := await frame()
		var ink := 0
		for y in shot.get_height():
			for x in shot.get_width():
				var pixel := shot.get_pixel(x,y)
				if pixel.b > pixel.g and pixel.v < 0.18 and plain.get_pixel(x,y).v > pixel.v + 0.05:
					ink += 1
		print(group, " dark ink pixels ", ink)
		# At this fixed 720p view the old 2/1 px passes covered ~1,050/7,200
		# pixels. Require a visible increase even with driver variation.
		var minimum := 1500 if group == "car" else 10000
		failed = failed or ink < minimum
		for j in materials.size():
			materials[j].next_pass = passes[j]
	# No direct sun. The road under the chase camera must retain a violet fill.
	world.get_node("sun").rotation_degrees = Vector3(90, 0, 0)
	var shade := await frame()
	var road := shade.get_pixel(shade.get_width()/2, shade.get_height()-10)
	print("Shaded road ", road.to_html(false))
	failed = failed or road.b <= maxf(road.r,road.g) or road.b < 0.12
	quit(1 if failed else 0)
