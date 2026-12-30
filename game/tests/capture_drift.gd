extends SceneTree

# Reproducible McEwen slide, route © OpenStreetMap contributors.
# Seed velocity and yaw only. Live chassis contacts drive the effects.
const View := preload("res://scripts/chassis_view.gd")
const Chassis := preload("res://scripts/chassis.gd")
var car: Chassis
var start_pose: Transform3D
var velocity: Vector3
var tick := 0

func _initialize() -> void:
	run.call_deferred()

func launch() -> void:
	car.global_transform = start_pose
	car.linear_velocity = velocity
	car.angular_velocity = Vector3.ZERO
	for w in car.wheels:
		w.tire.omega = -velocity.dot(start_pose.basis.z) / Chassis.Coupe.R
		w.tire.filtered = Vector2.ZERO
	car.reset_physics_interpolation()

func repeat_slide() -> void:
	if tick % 54 == 0:
		launch()
	tick += 1

func run() -> void:
	if DisplayServer.get_name() == "headless" or root.size != Vector2i(1280, 720):
		push_error("Use a rendered 1280×720 window")
		quit(1)
		return
	var world := preload("res://scenes/main.tscn").instantiate()
	# Access the route before handing off to the normal chassis and powertrain.
	world.start_arcade = true
	root.add_child(world)
	var arcade := world.get_node("car")
	var path: Array[Vector3] = arcade.centerline
	var direction := (path[351] - path[350]).normalized()
	var slope := Basis.looking_at(direction)
	start_pose = Transform3D(slope * Basis(Vector3.UP, deg_to_rad(22)),
			path[350] + direction * 4 + slope.y * .50)
	velocity = direction * 26
	arcade.transform = start_pose
	world._start_chassis()
	car = world.get_node("car")
	var camera := root.get_camera_3d()
	var view := camera.get_parent() as View
	var fx := view.effects
	var preset := "dusk" if world.last_light else "gold"
	print(preset, " size ", root.size, " FX ", fx.enabled)
	if "--profile" in OS.get_cmdline_user_args():
		physics_frame.connect(repeat_slide)
		for i in 45:
			await process_frame
		var samples := PackedFloat64Array()
		var active := 0
		var last := Time.get_ticks_usec()
		for i in 600:
			await process_frame
			var now := Time.get_ticks_usec()
			samples.append((now - last) / 1000.0)
			last = now
			if fx.puff_count and fx.mark_count and fx.lines.visible:
				active += 1
		samples.sort()
		var p95 := samples[569]
		print("Median %.2f ms, P95 %.2f ms, active %d/600, draws %d" % [
			samples[300], p95, active, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		quit(int(p95 > 16.67 or (fx.enabled and active < 540) or (not fx.enabled and active > 0)))
		return

	view.panel.hide()
	world.status.hide()
	launch()
	var failed := false
	for i in 54:
		await physics_frame
		if i in [12, 32, 50]:
			await RenderingServer.frame_post_draw
			var file := ProjectSettings.globalize_path("res://../drift-%s-%d.png" % [preset, i])
			print("tick %d slip %.2f° speed %.1f m/s FOV %.2f puffs %d marks %d" % [
				i, car.sideslip_deg, car.linear_velocity.length(), camera.fov, fx.puff_count, fx.mark_count])
			if root.get_texture().get_image().save_png(file) != OK:
				failed = true
			if fx.enabled and (not fx.puff_count or not fx.mark_count or not fx.lines.visible):
				failed = true
			if not fx.enabled and (fx.puff_count or fx.mark_count or fx.lines.visible or camera.fov != 60):
				failed = true
	quit(int(failed))
