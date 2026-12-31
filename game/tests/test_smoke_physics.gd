extends SceneTree

const Chassis := preload("res://scripts/chassis.gd")
const Effects := preload("res://scripts/drift_fx.gd")
const DT := 1.0 / 120

class Sample:
	var puffs := 0
	var width_at_birth := 0.0
	var coverage := 0.0
	var peak_live := 0

var fx := Effects.new()
var wheels: Array[Chassis.Wheel] = []
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func run() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	root.add_child(fx)
	fx.setup(camera)
	for i in 4:
		var wheel := Chassis.Wheel.new()
		wheel.contact = true
		wheel.normal = Vector3.UP
		wheel.point.x = i * .6
		wheel.load_n = 3000.0
		wheel.tire.surface = "asphalt"
		wheel.drive_direction = 1.0 if i >= 2 else 0.0
		wheels.append(wheel)

	check_puff_lifecycle()
	var coupe := burnout()
	var light := burnout("light-roadster")
	var muscle := burnout("supercharged-muscle")
	check(light.puffs > 0 and light.coverage > 0.0, "Light roadster still makes smoke")
	check(muscle.puffs >= 2 * light.puffs, "Muscle emits at least twice the roadster's puff count")
	check(muscle.coverage >= 2.0 * light.coverage, "Muscle produces at least twice the roadster's coverage")
	check(muscle.width_at_birth > light.width_at_birth, "Muscle puffs are wider at birth")
	check(coupe.puffs < muscle.puffs and coupe.width_at_birth < muscle.width_at_birth
			and coupe.peak_live <= 30, "The coupe has a modest burnout plume")
	check(coupe.puffs >= 6 and coupe.puffs <= 11, "Coupe total ~25% of prior burnout output")
	for comparison: Sample in [
		burnout("light-roadster", 1650.0),
		burnout("light-roadster", 1000.0, 265.0),
		burnout("light-roadster", 1000.0, 86.0, 28.0),
		burnout("light-roadster", 1000.0, 86.0, 15.0, 2000.0),
	]:
		check(comparison.puffs > light.puffs and comparison.width_at_birth > light.width_at_birth,
				"Each increase in mass, power, tread speed or slip work raises count and width")

	for ground in ["gravel", "air"]:
		wheels[2].tire.surface = ground
		wheels[3].tire.surface = ground
		check(burnout("supercharged-muscle").puffs == 0, "No burnout smoke on " + ground)
	for wheel in wheels:
		wheel.tire.surface = "asphalt"
		wheel.load_n = 0.0
	check(burnout("supercharged-muscle").puffs == 0, "An unloaded wheel has no smoke")

	print("Smoke physics failures: ", failures)
	quit(int(failures != 0))

func check_puff_lifecycle() -> void:
	fx.configure_smoke("supercharged-muscle")
	var front := wheels[0]
	front.tire.angle_deg = 29.0
	front.tire.force.y = 2600.0
	front.velocity.y = 5.0
	fx.step(DT, 16.0, wheels, 0.0)
	front.point.z -= .4
	fx.step(DT, 16.0, wheels, 0.0)
	check(fx.emissions == Vector4i.ZERO and fx.mark_count == 1,
			"Front lateral slip leaves a mark and no smoke in RWD")
	front.drive_direction = 1.0
	front.tire.omega = 30.0 / Chassis.Tire.R
	front.tire.force.x = 2400.0
	front.tire.ratio = 2.0
	fx.step(DT, 6.0, wheels, 0.0)
	check(fx.emissions.x == 0, "Front powered smoke also requires the AWD split")
	for wheel in wheels:
		wheel.drive_direction = 1.0
		wheel.tire.omega = front.tire.omega
		wheel.tire.force.x = front.tire.force.x
		wheel.tire.ratio = front.tire.ratio
	fx.step(DT, 6.0, wheels, .40)
	check(fx.emissions.x > 0 and fx.emissions.z > 0, "Powered AWD wheels emit on both axles")
	var puff := fx.smoke.puffs[2]
	var origin := puff.position
	var birth_width := puff.width
	var birth_opacity := puff.opacity
	check(origin.distance_to(wheels[2].point) < birth_width, "The rear puff is born at contact")
	for wheel in wheels:
		wheel.drive_direction = 0.0
		wheel.tire.angle_deg = 0.0
	fx.step(DT, 0.0, wheels)
	check(puff.width == birth_width and puff.opacity == birth_opacity, "The birth pose holds")
	for tick in 50:
		fx.step(DT, 0.0, wheels)
	check(puff.position.y > origin.y and puff.width > birth_width and puff.opacity < birth_opacity,
			"Puff rises, grows and fades")
	for tick in 2:
		fx.step(DT, 0.0, wheels)
	var fade_width := puff.width
	var fade_opacity := puff.opacity
	fx.step(DT, 0.0, wheels)
	check(puff.width == fade_width and puff.opacity == fade_opacity, "A late fade pose holds")
	for tick in 13:
		fx.step(DT, 0.0, wheels)
	check(fx.puff_count == 0 and puff.opacity == 0.0, "Smoke expires by 0.55 seconds")
	for wheel in wheels:
		wheel.drive_direction = 1.0
	for tick in 240:
		fx.step(DT, 6.0, wheels, .40)
	var indices: PackedInt32Array = fx.smoke.mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	print("AWD puffs FL/FR/RL/RR: %s, %d live, %d triangles per cluster" %
			[fx.emissions, fx.puff_count, indices.size() / 3.0])
	check(fx.smoke.puffs.size() == 64 and fx.puff_count <= 64
			and fx.emissions.x < fx.emissions.z and fx.emissions.z > 64,
			"The saturated pool recycles and stays rear-dominant in AWD")
	fx.clear()
	check(fx.puff_count == 0 and fx.emissions == Vector4i.ZERO
			and fx.smoke.mesh.visible_instance_count == 0, "Reset clears the rendered pool")
	fx.configure_smoke("")
	for i in wheels.size():
		wheels[i].drive_direction = 1.0 if i >= 2 else 0.0

func burnout(archetype := "", mass_kg := 0.0, rated_kw := 0.0, tread_mps := 15.0,
		force_n := 900.0) -> Sample:
	fx.clear()
	if not archetype.is_empty():
		fx.configure_smoke(archetype, mass_kg, rated_kw)
	var ground_mps := tread_mps - 9.0
	for wheel in wheels:
		wheel.tire.ratio = 1.0
		wheel.tire.omega = tread_mps / Chassis.Tire.R
		wheel.tire.force.x = force_n
		wheel.velocity.x = ground_mps
	var sample := Sample.new()
	for tick in 120:
		fx.step(DT, ground_mps, wheels, 0.0)
		for puff in fx.smoke.puffs:
			if puff.opacity <= 0.0:
				continue
			var width := puff.width
			if tick == 0:
				sample.width_at_birth = maxf(sample.width_at_birth, width)
			sample.coverage += width * width * puff.opacity * DT
		sample.peak_live = maxi(sample.peak_live, fx.puff_count)
	sample.puffs = fx.emissions.z + fx.emissions.w
	check(fx.emissions.x == 0 and fx.emissions.y == 0, "Undriven front tires stay clear")
	print("%s: %d puffs, %.3f m at birth, %.3f m²·s coverage, %d peak live" %
			[archetype if not archetype.is_empty() else "current coupe",
			sample.puffs, sample.width_at_birth, sample.coverage, sample.peak_live])
	return sample
