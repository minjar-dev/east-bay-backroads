extends SceneTree

# Max lateral g vs speed on flat dry asphalt. Holds a steady steer input and
# records peak summed lateral tire force / (mass * G). Downforce should make
# the high-speed number rise vs low speed while staying within the spec band.
const Chassis := preload("res://scripts/chassis.gd")
const HZ := 120
const STEER := 0.5
const SETTLE_S := 1.0
const MEASURE_S := 2.5
const SPEEDS := [15.0, 25.0, 35.0]  # m/s
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	ground.set_meta("surface", "asphalt")
	root.add_child(ground)
	check(Engine.physics_ticks_per_second == HZ, "Expected 120 Hz")

	var results := []
	for speed in SPEEDS:
		var car := Chassis.new()
		car.position.y = car.com_height
		car.linear_velocity = Vector3.FORWARD * speed
		car.keyboard_request = false
		car.drag_n_per_mps2 = 0.0
		car.rolling_coefficient = 0.0
		car.steer_request = STEER
		root.add_child(car)

		var settle_ticks := int(SETTLE_S * HZ)
		var measure_ticks := int(MEASURE_S * HZ)
		var peak_lat_g := 0.0
		var sampled := 0
		var tick := 0
		while tick < settle_ticks + measure_ticks:
			await physics_frame
			tick += 1
			if tick > settle_ticks:
				var lateral := 0.0
				for w in car.wheels:
					lateral += w.tire.force.y
				peak_lat_g = maxf(peak_lat_g, absf(lateral) / (car.mass * Chassis.G))
				sampled += 1
		car.free()
		results.append([speed, peak_lat_g])
		print("Lateral g: %.0f m/s -> peak %.3f g (sampled %d ticks)" % [speed, peak_lat_g, sampled])

	# Downforce: lateral grip capacity grows with speed.
	var g_low := results[0][1]
	var g_high := results[2][1]
	check(g_high >= g_low, "Lateral g at 35 m/s (%.3f) should exceed 15 m/s (%.3f) with downforce" % [g_high, g_low])
	# Sanity: within a plausible band (spec targets 0.95-1.10 g peak capability).
	for r in results:
		check(r[1] > 0.2 and r[1] < 1.3, "Lateral g %.3f at %.0f m/s out of sanity band" % [r[1], r[0]])
	print("Lateral-g failures: ", failures)
	quit(int(failures > 0))
