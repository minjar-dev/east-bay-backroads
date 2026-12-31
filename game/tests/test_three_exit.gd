extends SceneTree

# Handling test 01. See docs/m3-three-exit.md. Route © OpenStreetMap contributors.
const Chassis := preload("res://scripts/chassis.gd")
const ENTRY_MPS := 21.0
const BEND := 352
const GATE_M := 25.0
const HZ := 120
const DRIVES := ["cautious", "smooth", "early", "lift"]
var failures := 0
var capture := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func check_drives(results: Dictionary) -> void:
	var cautious: Dictionary = results.cautious
	var smooth: Dictionary = results.smooth
	var early: Dictionary = results.early
	var lift: Dictionary = results.lift
	check(cautious.paved and smooth.paved, "Both clean exits must stay on the ribbon")
	check(smooth.speed >= cautious.speed + 1.0, "Squeeze must beat waiting for straight wheels")
	for clean: Dictionary in [cautious, smooth]:
		check(absf(early.speed - clean.speed) >= 1.0, "Early power must change gate speed")
	check(not early.paved and early.offset > smooth.offset, "Early power must cost pavement")
	check(lift.paved and lift.offset < early.offset, "Lift must recover a paved line")
	check(lift.speed < smooth.speed, "Squeeze must be the fastest clean exit")

func check_repeat(name: String, first: Dictionary, repeat: Dictionary) -> void:
	check(first.paved == repeat.paved, name + " pavement changed")
	check(absf(first.speed - repeat.speed) <= .02 * first.speed, name + " speed changed")
	check(absf(first.offset - repeat.offset) <= .10, name + " line changed")
	check(absf(first.mean - repeat.mean) <= .01 and absf(first.peak - repeat.peak) <= .01,
			name + " tire utilization changed")

func run() -> void:
	var world := preload("res://scenes/main.tscn").instantiate()
	capture = "--capture" in OS.get_cmdline_user_args()
	if capture and DisplayServer.get_name() == "headless":
		push_error("Gate screenshots require a display")
		quit(1)
		return
	world.show_roadside = capture
	world.start_arcade = true
	root.add_child(world)
	if not world.has_node("road") or not world.has_node("terrain"):
		push_error("Missing collision meshes. Check the README asset build.")
		quit(1)
		return
	var arcade := world.get_node("car")
	var route: Array[Vector3] = arcade.centerline
	if Engine.physics_ticks_per_second != HZ or route.size() != 462 or route[BEND + 1].y <= route[BEND].y:
		push_error("Expected 120 Hz and the uphill M1 fixture. Check the README asset build.")
		quit(1)
		return
	var width: float = arcade.road_half_width
	world._start_chassis()
	world.get_node("car").free()
	var baseline := {}
	for attempt in 2:
		var results := {}
		for name: String in DRIVES:
			var result: Dictionary = await drive(world, route, width, name, capture and attempt == 0)
			if name != "cautious":
				check(absf(result.entry - results.cautious.entry) < .01, "Different approach speed")
			check(result.speed > 0, name + " did not cross the gate")
			check(result.mean > 0 and result.peak <= 1.001, name + " invalid grip usage")
			results[name] = result
			if attempt > 0:
				check_repeat(name, baseline[name], result)
		check_drives(results)
		baseline = results
	if "--sweep" in OS.get_cmdline_user_args():
		for ms in range(30, 81, 10):
			print("Diagnostic relaxation %d ms" % ms)
			for name: String in DRIVES:
				await drive(world, route, width, name, false, ms / 1000.0)
	print("Three-exit failures: ", failures)
	quit(0 if failures == 0 else 1)

# Signed distance to the plane through the bend, measured along the exit.
# Share one steering trace. Only the raw trigger changes between passes.
func trigger(name: String, d: float) -> float:
	match name:
		"cautious": return 1.0 if d >= 6.0 else 0.0
		"smooth": return smoothstep(-5.0, 6.0, d)
		"early": return 1.0 if d >= -10.0 else 0.0
		"lift": return 1.0 if (-10.0 <= d and d < -7.5) or d >= 7.0 else 0.0
	return 0.0

func drive(world: Node, route: Array[Vector3], width: float, name: String,
		take_shot: bool, relaxation_s := 0.0) -> Dictionary:
	var corner := route[BEND]
	var approach := (corner - route[BEND - 1]).normalized()
	var incoming := (route[BEND - 1] - corner).slide(Vector3.UP)
	var outgoing := (route[BEND + 1] - corner).slide(Vector3.UP)
	var axis := outgoing.normalized()
	# A fresh chassis initializes wheel spin from velocity and clears all filters.
	var car := Chassis.new()
	if relaxation_s > 0:
		car.relaxation_s = relaxation_s
	car.set_route(route, width)
	car.basis = Basis.looking_at(approach)
	car.position = corner - approach * 22.0 + car.basis.y * car.com_height
	car.linear_velocity = approach * ENTRY_MPS
	car.keyboard_request = false
	world.add_child(car)

	var fx: Node3D
	var fx_camera: Camera3D
	var peak_puffs := 0
	var limit_wheel_use := 0.0
	var limit_shot := false
	var capture_limit := take_shot and name == "smooth" and "--smoke-scale" in OS.get_cmdline_user_args()
	if name == "smooth":
		fx_camera = Camera3D.new()
		world.add_child(fx_camera)
		fx = preload("res://scripts/drift_fx.gd").new()
		world.add_child(fx)
		fx.setup(fx_camera)
	var entry := 0.0
	var full_under_lock := false
	var peak := 0.0
	var total := 0.0
	var samples := 0
	var offset := 0.0
	var slip := 0.0
	var shoulder_ticks := 0
	var lift_ticks := 0
	var speed := 0.0
	var last_d := (car.position - corner).dot(axis)
	var last_speed := ENTRY_MPS
	for tick in 5 * HZ:
		await physics_frame
		var delta := (car.position - corner).slide(Vector3.UP)
		var d := delta.dot(axis)
		var v := car.linear_velocity.length()
		var lock := smoothstep(-13.0, -10.0, d) * (1.0 - smoothstep(-5.0, 6.0, d))
		car.steer_request = .37 * lock
		if fx != null:
			fx_camera.global_basis = car.global_basis
			fx.step(1.0 / HZ, v, car.wheels, car.powertrain.front_share)
			peak_puffs = maxi(peak_puffs, fx.puff_count)
			for wheel in car.wheels:
				limit_wheel_use = maxf(limit_wheel_use, wheel.tire.utilization)
		var rt := trigger(name, d)
		car.controls.pedals(rt, 0, false, false, false, false, false, v, 1.0 / HZ)
		if d >= -10.0:
			if last_d < -10.0:
				entry = v
			if car.controls.throttle >= .999 and absf(car.steering.angle) > deg_to_rad(1):
				full_under_lock = true
			if name == "lift" and rt == 0.0:
				lift_ticks += 1
			slip = maxf(slip, absf(car.sideslip_deg))
			var a := Geometry3D.get_closest_point_to_segment(delta, Vector3.ZERO, incoming)
			var b := Geometry3D.get_closest_point_to_segment(delta, Vector3.ZERO, outgoing)
			offset = maxf(offset, minf(delta.distance_to(a), delta.distance_to(b)))
			var off := false
			for w in car.wheels:
				peak = maxf(peak, w.tire.utilization)
				total += w.tire.utilization
				samples += 1
				if w.tire.surface in ["grass", "gravel"]:
					off = true
			if off:
				shoulder_ticks += 1
		if d >= GATE_M:
			speed = lerpf(last_speed, v, inverse_lerp(last_d, d, GATE_M))
			break
		last_d = d
		last_speed = v
		if capture_limit and not limit_shot and limit_wheel_use >= .95:
			await capture_gate(world, car, name, false)
			limit_shot = true
	check(full_under_lock == (name in ["early", "lift"]), name + " unexpected throttle timing")
	if fx != null:
		check(limit_wheel_use >= .90 and peak_puffs <= 2, "Smooth exit reaches the limit with near-zero smoke")
		print("Smooth exit peak tire use %.3f, peak visible smoke %d" % [limit_wheel_use, peak_puffs])
	if take_shot and not limit_shot and (name == "smooth" or "--smoke-scale" not in OS.get_cmdline_user_args()):
		await capture_gate(world, car, name)
	if fx != null:
		fx.free()
		fx_camera.free()
	car.free()
	var mean := total / maxi(samples, 1)
	print(("%s entry %.3f gate %.3f m/s peak/mean %.2f/%.2f%% offset %.3f m " +
			"slip %.2f deg shoulder %d ticks lift %.3f s") % [
			name, entry, speed, peak * 100, mean * 100, offset, slip, shoulder_ticks, float(lift_ticks) / HZ])
	return {"entry": entry, "speed": speed, "peak": peak, "mean": mean, "offset": offset,
			"paved": shoulder_ticks == 0}

func capture_gate(world: Node, car: Chassis, name: String, pause := true) -> void:
	# Match the chassis view without sampling a connected controller.
	var camera := Camera3D.new()
	camera.fov = 60
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	world.add_child(camera)
	var layer := CanvasLayer.new()
	var hud := preload("res://scripts/traction_hud.gd").new()
	hud.position = Vector2(1128, 48)
	for i in 4:
		hud.values[i] = car.wheels[i].tire.utilization
		hud.colors[i] = Color("ef4b45") if hud.values[i] >= .95 else Color("f0a43a") if hud.values[i] >= .70 else Color("55a9d6")
	layer.add_child(hud)
	world.add_child(layer)
	camera.current = true
	var forward := -car.global_basis.z.slide(Vector3.UP).normalized()
	camera.position = car.position - forward * 5.5 + Vector3.UP * 1.8
	camera.look_at(car.position + Vector3.UP * .35)
	if pause:
		car.freeze = true
		car.reset_physics_interpolation()
	await RenderingServer.frame_post_draw
	var path := "user://exit-%s.jpg" % name
	if name == "smooth" and "--smoke-scale" in OS.get_cmdline_user_args():
		path = "res://../docs/art/shots/carquinez/smoke-scale-limit.jpg"
	check(root.get_texture().get_image().save_jpg(path, .94) == OK, "Failed to save " + path)
	print(ProjectSettings.globalize_path(path))
	layer.free()
	camera.free()
