extends SceneTree

# Review and profiling use the real car, tires and camera on the M1 route.
# Route © OpenStreetMap contributors.
const SmokeProfiles := preload("res://scripts/smoke_profiles.gd")
const Chassis := preload("res://scripts/chassis.gd")
const View := preload("res://scripts/chassis_view.gd")
const DT := 1.0 / 120
const SETTLE_TICKS := 60
const REPLAY_TICKS := 430
const MAX_FRAME_MS := 16.67
var car: Chassis
var view: View
var start: Transform3D
var tick := 0
var modulated := false
var smoke_profile := ""
var rear_drive := "--rwd" in OS.get_cmdline_user_args()

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() == "headless" or root.size != Vector2i(1280, 720):
		push_error("Use a rendered 1280×720 window")
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--smoke-profile="):
			smoke_profile = arg.trim_prefix("--smoke-profile=")
			if not SmokeProfiles.VEHICLES.has(smoke_profile):
				push_error("Unknown smoke profile: " + smoke_profile)
				quit(1)
				return
			rear_drive = true
	var world := preload("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	car = world.get_node("car") as Chassis
	view = root.get_camera_3d().get_parent() as View
	if rear_drive:
		car.powertrain.front_share = 0.0
	if not smoke_profile.is_empty():
		view.effects.configure_smoke(smoke_profile)
	start = car.transform
	view.set_physics_process(false)
	physics_frame.connect(replay)
	if "--profile" in OS.get_cmdline_user_args():
		await profile()
		return
	if rear_drive:
		if not smoke_profile.is_empty():
			view.panel.hide()
			view.traction_hud.hide()
			world.status.hide()
		var result := await capture("rwd", 110)
		quit(int(not result))
		return
	var spin := await capture("full-throttle", 145)
	modulated = true
	while tick != 1:
		await physics_frame
	var hook := await capture("hook-up", 290)
	quit(int(not (spin and hook)))

func replay() -> void:
	if tick == 0:
		car.global_transform = start
		car.reset_motion()
		car.reset_physics_interpolation()
		view.effects.clear()
		view.reset_physics_interpolation()
	var speed := -car.linear_velocity.dot(car.global_basis.z)
	var request := 0.0
	if tick >= SETTLE_TICKS:
		request = lerpf(.93, .78, smoothstep(7.0, 9.0, speed)) if modulated else 1.0
	car.controls.pedals(request, 0, false, false, tick < SETTLE_TICKS, false, false, speed, DT)
	view.update_feedback(DT, speed)
	if "--profile" not in OS.get_cmdline_user_args():
		var camera := view.camera
		var focus := car.global_position + Vector3.UP * .35
		if smoke_profile.is_empty():
			camera.global_position += camera.global_basis.x * 1.5 + Vector3.UP * .30
		else:
			var rear := car.global_basis.z.slide(Vector3.UP).normalized()
			camera.global_position = focus + rear * 2.2 + Vector3.UP * 2.2 + Vector3.UP.cross(rear) * 7.3
			focus += rear * .7
		camera.look_at(focus)
	tick = (tick + 1) % REPLAY_TICKS

func capture(label: String, launch_tick: int) -> bool:
	while tick < SETTLE_TICKS + launch_tick:
		await physics_frame
	await RenderingServer.frame_post_draw
	var ratios := PackedFloat32Array()
	var peak_slip := 0.0
	var paved := true
	for wheel in car.wheels:
		ratios.append(wheel.tire.ratio)
		paved = paved and wheel.on_pavement()
		peak_slip = maxf(peak_slip, absf(wheel.tire.ratio))
	var fx := view.effects
	print("%s at %.3f s: %.3f m/s, sideslip %.3f°, ratios %s, screech %.3f, %d puffs, %d marks" %
			[label, (tick - SETTLE_TICKS) * DT, car.linear_velocity.length(), car.sideslip_deg,
			ratios, view.feedback.squeal, fx.puff_count, fx.mark_count])
	var file := "res://../docs/art/shots/carquinez/m3-burnout-" + label + ".png"
	if rear_drive:
		file = "res://../docs/art/shots/carquinez/smoke-scale-rwd.png"
		print("RWD cumulative puffs FL/FR/RL/RR: ", fx.emissions)
	if not smoke_profile.is_empty():
		file = "res://../docs/art/shots/carquinez/cel-smoke-" + smoke_profile + ".png"
		print("Smoke profile: ", smoke_profile)
	var saved := root.get_texture().get_image().save_png(file) == OK
	var spinning := fx.puff_count > 0 and fx.mark_count > 0
	var hooked := peak_slip < .20 and fx.puff_count == 0
	var front_clear := not rear_drive or (fx.emissions.x == 0 and fx.emissions.y == 0)
	if not saved or not paved or not front_clear or not (spinning if label in ["full-throttle", "rwd"] else hooked):
		push_error("Capture did not produce the requested state: " + label)
		return false
	return true

func profile() -> void:
	for i in 45:
		await process_frame
	var active := PackedFloat64Array()
	var continuous := PackedFloat64Array()
	var last := Time.get_ticks_usec()
	for i in 3600:
		await process_frame
		var now := Time.get_ticks_usec()
		var duration := (now - last) / 1000.0
		last = now
		if continuous.size() < 600:
			continuous.append(duration)
		if view.effects.puff_count > 0 and view.effects.mark_count > 0:
			active.append(duration)
		if active.size() == 600:
			break
	if active.size() != 600:
		push_error("Only %d frames with smoke and marks" % active.size())
		quit(1)
		return
	var continuous_p95 := report("Continuous replay", continuous)
	var active_p95 := report("Smoke and marks active", active)
	quit(int(maxf(continuous_p95, active_p95) > MAX_FRAME_MS))

func report(label: String, samples: PackedFloat64Array) -> float:
	samples.sort()
	var p95 := samples[569]
	print("%s: %d frames, median %.2f ms, P95 %.2f ms" % [label, samples.size(), samples[300], p95])
	return p95
