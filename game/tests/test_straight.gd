extends SceneTree

const Chassis := preload("res://scripts/chassis.gd")
const HZ := 120
const MPH := .44704
const SIXTY := 60 * MPH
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
	root.add_child(ground)
	check(Engine.physics_ticks_per_second == HZ, "Expected 120 Hz")
	var car := Chassis.new()
	car.position.y = car.com_height
	root.add_child(car)
	for tick in HZ:
		await physics_frame
	var elapsed := 0.0
	var previous := 0.0
	var speed := 0.0
	var last_gear := 1
	var sample := 0.0
	var peak_slip := 0.0
	for tick in 100 * HZ:
		car.controls.pedals(1,0,false,false,false,false,false,speed,1.0/HZ)
		await physics_frame
		speed = -car.linear_velocity.z
		if car.powertrain.gear != last_gear:
			check(car.powertrain.gear == last_gear + 1, "Gear hunting on full throttle")
			last_gear = car.powertrain.gear
			print("Gear %d at %.2f s, %.2f mph" % [last_gear, float(tick)/HZ, speed/MPH])
		if elapsed == 0:
			for w in car.wheels:
				peak_slip = maxf(peak_slip, w.tire.ratio)
			if speed >= SIXTY:
				check(peak_slip > .15 and absf(car.wheels[2].tire.ratio) < .15, "Launch slip and recovery")
				elapsed = (tick + inverse_lerp(previous, speed, SIXTY)) / HZ
				print("0-60 %.3f s (4.2-4.8), peak launch slip %.3f" % [elapsed, peak_slip])
		previous = speed
		if tick == 95 * HZ - 1:
			sample = speed
	print("Top %.2f mph (155-165), last 5 s change %.3f mph" % [speed/MPH, (speed-sample)/MPH])
	check(elapsed >= 4.2 and elapsed <= 4.8, "0-60 time")
	check(last_gear == 5 and absf(speed-sample) < .1*MPH, "Settled in fifth")
	check(speed/MPH >= 155 and speed/MPH <= 165, "Top speed")
	car.controls.throttle = 0
	for tick in HZ:
		await physics_frame
	check(-car.linear_velocity.z < speed - 1, "Coasts down on lift")
	car.free()

	car = Chassis.new()
	car.position.y = car.com_height
	car.linear_velocity = Vector3.FORWARD * SIXTY
	root.add_child(car)
	car.controls.brake = 1
	var slip := Vector2.ZERO
	var count := 0
	for tick in 5 * HZ:
		await physics_frame
		speed = -car.linear_velocity.z
		if tick > HZ/2 and speed > 5:
			slip -= Vector2(car.wheels[0].tire.ratio, car.wheels[2].tire.ratio)
			count += 1
		if speed < .05:
			break
	slip /= maxi(count, 1)
	var distance := -car.position.z
	print("60-0 %.2f m (34-38), mean front/rear slip %.3f/%.3f" % [distance,slip.x,slip.y])
	check(distance >= 34 and distance <= 38 and absf(speed) < .05, "Stopping distance")
	check(slip.x >= .10 and slip.x <= .15 and slip.y >= .10 and slip.y <= .15, "ABS slip")
	for tick in 2 * HZ:
		await physics_frame
	check(car.linear_velocity.length() < .05 and absf(car.position.z+distance)<.05, "Brake hold")
	print("Straight failures: ", failures)
	quit(int(failures > 0))
