extends SceneTree

# Dry slalom with the same entry speed, throttle and controller on both builds.
const Chassis := preload("res://scripts/chassis.gd")
const HZ := 120.0
const ENTRY_SPEED := 20.0
const GATE_SPACING := 27.0
const GATE_OFFSET := 1.75
const GATE_TOLERANCE := 1.55
const GATE_COUNT := 8
const MAX_TIME := 8.60

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	var car := Chassis.new()
	car.position.y = car.com_height
	car.linear_velocity = Vector3.FORWARD * ENTRY_SPEED
	car.keyboard_request = false
	root.add_child(car)

	var previous := car.position
	var misses := 0
	var crossed := 0
	var first := 0.0
	var elapsed := 0.0
	var worst_error := 0.0
	for tick in int(15 * HZ):
		await physics_frame
		var pos := car.position
		var progress := -pos.z
		var next_z := GATE_SPACING * (crossed + 1)
		if progress >= next_z:
			var fraction := inverse_lerp(-previous.z, progress, next_z)
			var crossing := (tick - 1 + fraction) / HZ
			var target_x := cos(PI * crossed) * GATE_OFFSET
			var error := absf(lerpf(previous.x, pos.x, fraction) - target_x)
			worst_error = maxf(worst_error, error)
			misses += int(error > GATE_TOLERANCE)
			if crossed == 0:
				first = crossing
			crossed += 1
			if crossed == GATE_COUNT:
				elapsed = crossing - first
				break
		previous = pos

		var aim_z := progress + 16.0
		var aim_x := cos(PI * ((aim_z + 3.0) / GATE_SPACING - 1.0)) * GATE_OFFSET
		var target := Vector3(aim_x - pos.x, 0.0, progress - aim_z)
		var local_x := target.dot(car.basis.x)
		var steering_angle := -atan(2.0 * 2.52 * local_x / target.length_squared())
		var lock := deg_to_rad(car.steering.limit_deg(car.linear_velocity.length()))
		var normalized := clampf(absf(steering_angle) / lock, 0.0, 1.0)
		var request := signf(steering_angle) * (0.05 + 0.95 * pow(normalized, 1.0 / 1.4))
		car.steer_request = clampf(request - car.angular_velocity.y * 0.2, -0.28, 0.28)
		var throttle := clampf(0.40 + (20.0 + car.linear_velocity.z) * 0.08, 0.0, 0.8)
		car.controls.pedals(throttle, 0.0, false, false, false, false, false, -car.linear_velocity.z, 1.0 / HZ)

	print("Slalom: gates %d/%d, misses %d, worst gate error %.3f m, first-to-last %.3f s" % [
		crossed, GATE_COUNT, misses, worst_error, elapsed])
	quit(int(crossed != GATE_COUNT or misses > 0 or elapsed <= 0 or elapsed > MAX_TIME))
