extends SceneTree

const Chassis := preload("res://scripts/chassis.gd")
const Controls := preload("res://scripts/controls.gd")
const HZ := 120
const DT := 1.0 / HZ
const SIXTY := 60.0 * .44704
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func measure_decel(command: float) -> float:
	var car := Chassis.new()
	car.position.y = car.com_height
	root.add_child(car)
	for tick in HZ:
		await physics_frame
	car.linear_velocity = Vector3.FORWARD * SIXTY
	car.controls.brake = command
	var previous := SIXTY
	var total := 0.0
	var count := 0
	for tick in 72:
		await physics_frame
		var speed := maxf(0, -car.linear_velocity.z)
		if tick >= 24:
			total += (previous - speed) / DT
			count += 1
		previous = speed
	car.free()
	await physics_frame
	return total / count

func run() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)

	var controls := Controls.new()
	for raw in [.2, .4, .6, .8, 1.0]:
		controls.pedals(raw, raw, false, false, false, false, false, 20.0, DT)
		var decel := await measure_decel(controls.brake)
		print("Pedal %3.0f%%: brake %5.1f%% throttle %5.1f%% decel %5.2f m/s²" % [
			raw * 100, controls.brake * 100, Controls.throttle_request(raw) * 100, decel])
	check(Controls.brake_request(.2) >= .25, "Twenty percent brake needs initial bite")
	check(Controls.brake_request(.6) > Controls.throttle_request(.6),
			"Brake response must lead throttle response")

	var car := Chassis.new()
	car.position.y = car.com_height
	root.add_child(car)
	for tick in HZ:
		await physics_frame
	car.linear_velocity = Vector3.FORWARD * SIXTY
	car.controls.brake = 1.0
	var previous_speed := -car.linear_velocity.z
	var distance := 0.0
	var peak_decel := 0.0
	var peak_tick := 0
	var samples: Array[float] = []
	var history: Array[float] = []
	var saw_abs := false
	for tick in 5 * HZ:
		await physics_frame
		var speed := maxf(0, -car.linear_velocity.z)
		distance += .5 * (previous_speed + speed) * DT
		var decel := (previous_speed - speed) / DT
		samples.append(decel)
		if samples.size() > 6:
			samples.pop_front()
		var sustained := 0.0
		for sample in samples:
			sustained += sample / samples.size()
		if sustained > peak_decel:
			peak_decel = sustained
		history.append(sustained)
		saw_abs = saw_abs or car.abs_active()
		previous_speed = speed
		if speed < .05:
			break
	for tick in history.size():
		if history[tick] >= peak_decel * .95:
			peak_tick = tick
			break
	print("60-0 %.2f m, peak sustained decel %.3f m/s², time-to-95%% %.3f s" % [
		distance, peak_decel, float(peak_tick + 1) / HZ])
	check(distance >= 34 and distance <= 38, "Dry stopping distance")
	check(float(peak_tick + 1) / HZ <= .30, "Peak deceleration response")
	check(saw_abs, "Full stop must expose active ABS feedback")
	print("ABS intervention observed: ", saw_abs)
	car.free()
	print("Pedal failures: ", failures)
	quit(int(failures > 0))
