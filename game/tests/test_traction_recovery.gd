extends SceneTree

# M3 slice 3 recovery fixture. Level dry asphalt, no stability control.
const Chassis := preload("res://scripts/chassis.gd")
const HZ := 120
const CASES := [Vector2(15, 8), Vector2(20, 15), Vector2(25, 25), Vector2(25, 35), Vector2(25, 45)]
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func run() -> void:
	var ground := StaticBody3D.new()
	ground.set_meta("surface", "asphalt")
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	for setup: Vector2 in CASES:
		for direction in [-1.0, 1.0]:
			var successes := 0
			var reference := {}
			for repeat in 5:
				var result := await recover(ground, setup.x, setup.y * direction, 0.0, .35)
				successes += int(result.success)
				if repeat == 0:
					reference = result
				else:
					check(absf(result.displacement - reference.displacement) <= .10,
							"%.0f deg mirrored repeat displacement" % setup.y)
					if result.settle > 0 and reference.settle > 0:
						check(absf(result.settle - reference.settle) <= maxf(.02 * reference.settle, 1.0 / HZ),
								"%.0f deg mirrored repeat settle" % setup.y)
			if setup.y <= 35:
				check(successes == 5, "%.0f deg direction %+.0f must recover 5/5" % [setup.y, direction])
			else:
				check(successes >= 3, "45 deg prompt catch at least 3/5")
				var late_success := 0
				for repeat in 5:
					late_success += int((await recover(ground, setup.x, setup.y * direction, .30, .35)).success)
				check(late_success <= 2, "45 deg delayed catch must fail at least 3/5")
	# Throttle must balance the 25-degree recovery better than both extremes.
	for direction in [-1.0, 1.0]:
		var measured := await recover(ground, 25, 25 * direction, 0, .35)
		var coast := await recover(ground, 25, 25 * direction, 0, 0)
		var full := await recover(ground, 25, 25 * direction, 0, 1)
		check(measured.success and (not coast.success or measured.settle < coast.settle or measured.displacement < coast.displacement) and
				(not full.success or measured.settle < full.settle or measured.displacement < full.displacement),
				"35% throttle balances 25 deg")
	ground.free()
	print("Traction recovery failures: ", failures)
	quit(failures)

func recover(parent: Node, speed: float, angle: float, delay: float, throttle: float) -> Dictionary:
	var car := Chassis.new()
	car.position = Vector3.UP * car.com_height
	car.rotation.y = deg_to_rad(angle)
	car.linear_velocity = Vector3.FORWARD * speed
	car.keyboard_request = false
	parent.add_child(car)
	# Let suspension settle while preserving the prescribed chassis state.
	car.freeze = true
	for tick in int(.25 * HZ):
		await physics_frame
	car.freeze = false
	car.linear_velocity = Vector3.FORWARD * speed
	# A held chassis slide has a yaw state as well as a velocity angle.
	var held_yaw_factor := lerpf(.5, .3, smoothstep(35.0, 45.0, absf(angle)))
	car.angular_velocity = Vector3(0, -deg_to_rad(angle) * held_yaw_factor, 0)
	var max_displacement := 0.0
	var peak_yaw := 0.0
	var peak_use := 0.0
	var total_use := 0.0
	var samples := 0
	var settle := -1.0
	var caught := false
	var snapback := 0.0
	var outcome := "timeout"
	for tick in 5 * HZ:
		var elapsed := float(tick) / HZ
		var slip := car.sideslip_deg
		if elapsed >= delay:
			var heading_now := rad_to_deg(wrapf(car.rotation.y, -PI, PI))
			var yaw_rate := rad_to_deg(car.angular_velocity.y)
			var slip_divisor := lerpf(10.0, 5.0, smoothstep(8.0, 45.0, absf(angle)))
			var request := clampf(-slip / slip_divisor - yaw_rate / 30.0, -1, 1)
			var axis_control := clampf(-heading_now / 5.0 - yaw_rate / 20.0, -1, 1)
			var unwind_start := lerpf(12.0, 26.0, smoothstep(35.0, 45.0, absf(angle)))
			request = lerpf(axis_control, request, smoothstep(5.0, unwind_start, absf(slip)))
			car.steer_request = request
			car.controls.pedals(throttle if absf(slip) > 3 else .18, 0, false, false, false, false, false,
					car.linear_velocity.length(), 1.0 / HZ)
		else:
			car.steer_request = 0
			car.controls.pedals(.35, 0, false, false, false, false, false, speed, 1.0 / HZ)
		await physics_frame
		max_displacement = maxf(max_displacement, absf(car.position.x))
		peak_yaw = maxf(peak_yaw, absf(rad_to_deg(car.angular_velocity.y)))
		for w in car.wheels:
			peak_use = maxf(peak_use, w.tire.utilization)
			total_use += w.tire.utilization
			samples += 1
		if not caught and absf(car.sideslip_deg) < (3 if absf(angle) <= 15 else 5 if absf(angle) <= 25 else 7):
			caught = true
			settle = elapsed
		elif caught and signf(car.sideslip_deg) != signf(angle):
			snapback = maxf(snapback, absf(car.sideslip_deg))
		if car.position.z <= -35:
			outcome = "gate"
			break
		if absf(car.sideslip_deg) > 80 or max_displacement > 12:
			outcome = "spin"
			break
	var heading := absf(rad_to_deg(wrapf(car.rotation.y, -PI, PI)))
	var gate_slip := absf(car.sideslip_deg)
	var limit := 1.5 if absf(angle) == 8 else 2.5 if absf(angle) == 15 else 4.0 if absf(angle) == 25 else 6.0
	var success := outcome == "gate" and heading <= 5 and snapback <= 12 and (absf(angle) == 45 or max_displacement <= limit)
	print(("recovery %+.0f deg %.1f m/s peak yaw %.2f use peak/mean %.3f/%.3f " +
			"road %.3f settle %.3f snapback %.2f outcome %s heading %.2f slip %.2f") % [
			angle, speed, peak_yaw, peak_use, total_use / maxi(samples, 1), max_displacement,
			settle, snapback, outcome, heading, gate_slip])
	car.free()
	return {"success": success, "displacement": max_displacement, "settle": settle}
