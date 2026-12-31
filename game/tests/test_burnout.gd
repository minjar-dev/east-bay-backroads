extends SceneTree

const Chassis := preload("res://scripts/chassis.gd")
const DT := 1.0 / 120
const GATE := 15.0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	var bog := await launch("35% trigger", .35)
	var spin := await launch("100% trigger", 1.0)
	var hook := await launch("modulated", .93)
	var keyboard := await launch("W", 0.0)
	ground.set_meta("surface", "gravel")
	var loose := await launch("100% gravel", 1.0)
	ground.set_meta("surface", "asphalt")
	var rear := await launch("100% RWD", 1.0, 0.0)

	check(bog.ratios.z < .20, "Low throttle stays below the spin threshold")
	check(spin.ratios.z > .30 and spin.spin_seconds >= .10 and spin.angle < 3,
			"Full throttle spins the rear axle while the car tracks straight")
	check(spin.demand.z > 1.0 and bog.demand.z < 1.0, "Drive crosses the rear grip limit")
	check(hook.spin_seconds < spin.spin_seconds and hook.gate < minf(bog.gate, spin.gate),
			"Trigger modulation hooks up and wins the 15 m launch")
	check(keyboard.ratios.z > .30, "The normal keyboard ramp can break traction")
	check(loose.ratios.z > spin.ratios.z, "Lower surface grip increases spin at the same input")
	check(rear.torque.x == 0 and rear.torque.y == 0 and rear.ratios.z > .30
			and rear.ratios.w > .30 and maxf(rear.ratios.x, rear.ratios.y) < .20,
			"Rear drive spins the powered axle with no front torque")
	print("Burnout failures: ", failures)
	quit(int(failures > 0))

func launch(label: String, trigger: float, front_share := .40) -> Dictionary:
	var car := Chassis.new()
	car.position.y = .50
	car.keyboard_request = false
	car.powertrain.front_share = front_share
	root.add_child(car)
	for tick in 60:
		await physics_frame
	var camera := Camera3D.new()
	root.add_child(camera)
	var effects := preload("res://scripts/drift_fx.gd").new()
	root.add_child(effects)
	effects.setup(camera)
	var start := car.position
	var ratios := Vector4.ZERO
	var demand := Vector4.ZERO
	var torque := Vector4.ZERO
	var angle := 0.0
	var spin_seconds := 0.0
	var gate := INF
	var distance := 0.0
	for tick in 1800:
		var pedal := trigger
		if label == "modulated":
			pedal = lerpf(trigger, 1.0, smoothstep(10.0, 14.0, -car.linear_velocity.z))
		car.controls.pedals(pedal, 0, label == "W", false, false, false, false,
				-car.linear_velocity.z, DT)
		await physics_frame
		effects.step(DT, -car.linear_velocity.z, car.wheels, front_share)
		var previous := distance
		distance = start.z - car.position.z
		var slipping := false
		for i in 4:
			var w := car.wheels[i]
			ratios[i] = maxf(ratios[i], w.tire.ratio)
			torque[i] = maxf(torque[i], absf(w.tire.drive_nm))
			if w.load_n > 0:
				var capacity := w.tire.capacity(w.load_n, w.tire.surface) * Chassis.Coupe.R
				demand[i] = maxf(demand[i], w.tire.drive_nm / capacity)
			slipping = slipping or w.tire.ratio > .20
		if slipping:
			spin_seconds += DT
		angle = maxf(angle, absf(car.sideslip_deg))
		if distance >= GATE:
			gate = (tick + inverse_lerp(previous, distance, GATE)) * DT
			break
	print(("%s: peak slip FL/FR/RL/RR %.3f/%.3f/%.3f/%.3f " +
			"peak torque/grip %.2f/%.2f/%.2f/%.2f >.20 %.3f s sideslip %.3f° 15 m %.3f s") %
			[label, ratios.x, ratios.y, ratios.z, ratios.w,
			demand.x, demand.y, demand.z, demand.w, spin_seconds, angle, gate])
	check(is_finite(gate), label + " reaches the gate")
	var emissions := effects.emissions
	if label == "100% RWD":
		print("RWD front/rear emissions: ", emissions.x + emissions.y, "/", emissions.z + emissions.w)
		check(emissions.x == 0 and emissions.y == 0 and emissions.z >= 2 and emissions.w >= 2,
				"Standing RWD burnout emits repeatedly from both rear tires with zero front puffs")
	if label == "35% trigger":
		check(emissions == Vector4i.ZERO, "Gentle acceleration does not produce smoke")
	effects.free()
	camera.free()
	car.free()
	return {"ratios": ratios, "demand": demand, "torque": torque, "angle": angle,
			"spin_seconds": spin_seconds, "gate": gate}
