extends SceneTree

const Catalog := preload("res://scripts/car_catalog.gd")
const Chassis := preload("res://scripts/chassis.gd")
const DriftFX := preload("res://scripts/drift_fx.gd")
const DT := 1.0 / 120.0
const MPH := 0.44704
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func run() -> void:
	var ground := StaticBody3D.new()
	var surface := CollisionShape3D.new()
	surface.shape = WorldBoundaryShape3D.new()
	ground.add_child(surface)
	root.add_child(ground)
	var camera := Camera3D.new()
	root.add_child(camera)
	var results := {}
	print("Car | 0–60 s | 110–120 s peak mph | mph gain 110–120 s | front/rear 0–3 s smoke")
	for id in Catalog.ORDER:
		results[id] = await measure(id, camera)
		var result: Dictionary = results[id]
		check(is_finite(result.launch) and result.top > 75, id + " must accelerate through 60 mph")
	check(results["light-roadster"].launch > results["gt-coupe"].launch + 2.0,
			"The lightweight roadster must be slower in a standing start")
	check(results["rally-sedan"].awd and results["rally-sedan"].grip > results["gt-coupe"].grip,
			"The rally sedan must drive both axles with more dry grip")
	var muscle: Dictionary = results["supercharged-muscle"]
	check(muscle.front_smoke == 0 and muscle.rear_smoke > 3 and muscle.rear_slip > .25,
			"The muscle car must spin and smoke its rear tires during the standing launch")
	print("Car archetype failures: ", failures)
	quit(int(failures > 0))

func measure(id: String, camera: Camera3D) -> Dictionary:
	var spec := Catalog.playable(id)
	var car := Chassis.new()
	car.car_id = id
	car.position.y = spec.com_height
	root.add_child(car)
	var effects := DriftFX.new()
	root.add_child(effects)
	effects.setup(camera)
	effects.configure_smoke("current-coupe" if id == Catalog.DEFAULT else id, spec.mass, spec.kw)
	for tick in 60:
		await physics_frame
	check(car.model.hubs.size() == 4 and car.model.get_node_or_null("Interior") != null,
			id + " should have four animated wheels and a driver interior")
	check(is_equal_approx(car.wheels[0].tire.radius, spec.radius), id + " running tire radius")
	check(is_equal_approx(car.wheels[2].mount.z - car.wheels[0].mount.z, spec.wheelbase),
			id + " running wheelbase")
	var launch := INF
	var speed := 0.0
	var final_window_start := 0.0
	var top := 0.0
	var rear_slip := 0.0
	for tick in 14400:
		car.controls.pedals(1, 0, false, false, false, false, false, speed, DT)
		await physics_frame
		var previous := speed
		speed = -car.linear_velocity.dot(car.basis.z)
		if is_inf(launch) and speed >= 60.0 * MPH:
			launch = (tick + inverse_lerp(previous, speed, 60.0 * MPH)) * DT
		if tick < 360:
			effects.step(DT, speed, car.wheels, car.powertrain.front_share, car.basis)
			rear_slip = maxf(rear_slip, maxf(car.wheels[2].tire.ratio, car.wheels[3].tire.ratio))
		if tick == 13200:
			final_window_start = speed
		if tick >= 13200:
			top = maxf(top, speed)
	var front_smoke := effects.emissions.x + effects.emissions.y
	var rear_smoke := effects.emissions.z + effects.emissions.w
	print("%s | %.3f | %.2f | %.3f | %d/%d  (rear slip %.3f)" %
			[id, launch, top / MPH, (top - final_window_start) / MPH, front_smoke, rear_smoke, rear_slip])
	var result := {"launch": launch, "top": top / MPH, "grip": car.peak_mu,
			"awd": car.powertrain.front_share > 0, "front_smoke": front_smoke,
			"rear_smoke": rear_smoke, "rear_slip": rear_slip}
	effects.free()
	car.free()
	return result
