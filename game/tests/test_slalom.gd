extends SceneTree

# Slalom handling check. Flat dry asphalt, no stability control.
# Drives a fixed-speed slalom through alternating gates and reports the
# first-to-last gate time and gate misses. Record the latest-main baseline
# time here after the baseline run, then tighten SLALOM_BASELINE_S.
const Chassis := preload("res://scripts/chassis.gd")
const HZ := 120
const SPEED := 20.0            # m/s (~45 mph)
const GATE_SPACING := 9.0      # m
const GATE_OFFSET := 3.0       # m, alternating sides
const GATE_COUNT := 8
# TODO: record this from latest main, then assert elapsed <= baseline.
const SLALOM_BASELINE_S := 999.0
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

	var gates := []
	for i in range(GATE_COUNT):
		var z := -(i + 1) * GATE_SPACING
		var x := GATE_OFFSET if i % 2 == 0 else -GATE_OFFSET
		gates.append(Vector3(x, 0.0, z))

	var car := Chassis.new()
	car.position.y = car.com_height
	car.linear_velocity = Vector3.FORWARD * SPEED
	car.keyboard_request = false
	car.drag_n_per_mps2 = 0.0
	car.rolling_coefficient = 0.0
	root.add_child(car)

	var gate_index := 0
	var passed := 0
	var missed := 0
	var start_tick := -1
	var finish_tick := -1
	var max_lateral_error := 0.0

	# Long enough to clear the last gate plus a settling margin.
	var limit := int((GATE_COUNT * GATE_SPACING / SPEED + 3.0) * HZ) + 120
	for tick in limit:
		await physics_frame
		if start_tick < 0:
			start_tick = tick
		var pos := car.global_position
		var forward := -car.global_basis.z
		if gate_index < gates.size():
			var gate := gates[gate_index]
			var to_gate := (gate - pos).slide(Vector3.UP)
			var right := forward.cross(Vector3.UP)
			max_lateral_error = maxf(max_lateral_error, absf(to_gate.dot(right)))
			# Steer toward the next gate.
			var angle := forward.signed_angle_to(to_gate.normalized(), Vector3.UP)
			car.steer_request = clampf(angle / deg_to_rad(35.0), -1.0, 1.0)
			car.controls.pedals(1.0, 0.0, false, false, false, false, false,
					-car.linear_velocity.z, 1.0 / HZ)
			# Passed the gate when the car's z is beyond the gate's z.
			if pos.z < gate.z - 0.5:
				if absf(pos.x - gate.x) <= GATE_OFFSET + 0.75:
					passed += 1
				else:
					missed += 1
				if finish_tick < 0:
					finish_tick = tick
				gate_index += 1

	var elapsed := (finish_tick - start_tick) / HZ if finish_tick >= 0 else -1.0
	print("Slalom: gates %d/%d, missed %d, max lateral error %.3f m, elapsed %.3f s (baseline %.3f)" % [
		passed, GATE_COUNT, missed, max_lateral_error, elapsed, SLALOM_BASELINE_S])
	check(passed == GATE_COUNT, "Slalom: did not pass all gates")
	check(missed == 0, "Slalom: missed a gate (wide line)")
	check(finish_tick >= 0, "Slalom: never reached the final gate")
	if SLALOM_BASELINE_S < 900.0:
		check(elapsed >= 0 and elapsed <= SLALOM_BASELINE_S,
				"Slalom: %.3f s exceeds baseline %.3f s" % [elapsed, SLALOM_BASELINE_S])
	print("Slalom failures: ", failures)
	quit(int(failures > 0))
