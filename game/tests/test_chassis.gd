extends SceneTree

const Chassis := preload("res://scripts/chassis.gd")
const WEIGHT := 1325.0 * 9.81
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func settle() -> void:
	for tick in 300:
		await physics_frame

func run() -> void:
	expect(Engine.physics_ticks_per_second == 120, "fixed step")
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	var car := Chassis.new()
	car.tires_enabled = false # Isolate spring moments from contact patch forces.
	car.position.y = 0.75
	root.add_child(car)
	await settle()
	var front := car.wheels[0].load_n + car.wheels[1].load_n
	print("Rest height %.4f, front %.1f N" % [car.position.y, front])
	expect(absf(car.position.y - 0.5) < 0.003, "ride height")
	for i in 4:
		var target := WEIGHT * (0.57 if i < 2 else 0.43) / 2
		expect(absf(car.wheels[i].load_n - target) < 15, "static wheel %d" % i)
	# A horizontal force at the pavement and its opposite at the CoM
	# isolate the moment without needing tires or a moving test rig.
	car.constant_torque = Vector3.LEFT * WEIGHT * 0.5
	await settle()
	var transfer := car.wheels[0].load_n + car.wheels[1].load_n - front
	var pitch := -rad_to_deg(car.rotation.x)
	print("Braking transfer %.1f N, pitch %.2f deg" % [transfer, pitch])
	var span := car.wheels[0].point.z - car.wheels[2].point.z
	# Tilted rays shift the support points relative to the center of mass.
	var rear_arm := car.wheels[2].point.z - car.position.z
	var predicted := WEIGHT * (rear_arm + 0.5) / -span - front
	print("Contact geometry predicts %.1f N" % predicted)
	expect(absf(transfer - predicted) < 15, "moment balance")
	expect(absf(transfer / (WEIGHT * 0.5 / 2.52) - 1) < 0.05, "one load transfer")
	expect(pitch >= 2 and pitch <= 4, "pitch")
	car.constant_torque = Vector3.RIGHT * WEIGHT * 0.8 * 0.5
	await settle()
	var squat := rad_to_deg(car.rotation.x)
	print("Squat at 0.8 g %.2f deg" % squat)
	expect(squat >= 1.5 and squat <= 3, "squat")
	car.constant_torque = Vector3.BACK * WEIGHT * 0.5
	await settle()
	var roll := rad_to_deg(car.rotation.z)
	print("Roll %.2f deg" % roll)
	expect(roll >= 3 and roll <= 5, "roll")
	expect(car.wheels[0].load_n > car.wheels[1].load_n, "outside wheel loaded")
	ground.free()
	car.constant_torque = Vector3.ZERO
	for tick in 12:
		await physics_frame
	for wheel in car.wheels:
		expect(not wheel.contact and wheel.load_n == 0, "airborne release")
	expect(car.linear_velocity.y < -0.7, "free fall")
	car.free()
	print("Chassis failures: ", failures)
	quit(failures)
