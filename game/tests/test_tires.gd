extends SceneTree

const Tire := preload("res://scripts/tire.gd")
const Steering := preload("res://scripts/steering.gd")
const Chassis := preload("res://scripts/chassis.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func _initialize() -> void:
	for degrees in range(-90, 91):
		var positive := Tire.demand(0, absf(degrees)).y
		var signed := Tire.demand(0, degrees).y
		check(absf(absf(signed) - absf(positive)) <= .005, "lateral sign symmetry %d" % degrees)
	for p in Tire.LAT:
		check(absf(absf(Tire.demand(0, p.x).y) - p.y) <= .005, "lateral knot %.0f" % p.x)
	for i in range(5, Tire.LAT.size()):
		check(Tire.LAT[i].y <= Tire.LAT[i - 1].y, "monotonic post-peak")
	check(Tire.curve(Tire.LAT, 30) >= .7799 and Tire.curve(Tire.LAT, 45) >= .6999, "recovery residual grip")
	for p in [Vector2(2,.4), Vector2(8,1), Vector2(20,.96), Vector2(90,.6)]:
		check(absf(Tire.demand(0, p.x).y + p.y) < .001, "lateral curve")
	for p in [Vector2(.03,.45), Vector2(.12,1), Vector2(.4,.85), Vector2(1,.7), Vector2(2,.60), Vector2(4,.60)]:
		check(absf(Tire.demand(p.x, 0).x - p.y) < .001, "longitudinal curve")
	var combined := Tire.demand(.12, 8)
	check(absf(combined.length()-1) < .001 and combined.x < .75 and combined.y < -.65, "ellipse")
	check(combined.is_equal_approx(-Tire.demand(-.12,-8)), "symmetry")
	var tire := Tire.new()
	check(is_equal_approx(tire.capacity(3000, "asphalt"), 3300.0), "dry grip")
	check(is_equal_approx(tire.capacity(6000,"gravel")/3300, .75*pow(2,.92)), "load sensitivity")
	tire.omega = 20 / .315
	tire.step(Vector2(20, 20*tan(deg_to_rad(8))), 3000, "asphalt", 0.05)
	check(absf(tire.filtered.y + .632) < .01, "relaxation")
	tire.step(Vector2.ZERO, 0, "air", 1.0/120)
	check(tire.force == Vector2.ZERO, "release")
	var steering := Steering.new()
	for p in [Vector2(0,35),Vector2(20,31),Vector2(40,22),Vector2(60,15),Vector2(80,10),Vector2(100,7),Vector2(120,5),Vector2(150,3.5)]:
		check(absf(steering.limit_deg(p.x*.44704)-p.y)<.001,"steer limit")
	for i in 15:
		steering.step(1,true,0,0,0,1.0/120)
	check(absf(steering.input-.5)<.001,"keyboard ramp")
	for i in 10:
		steering.step(0,true,0,0,0,1.0/120)
	check(steering.input == 0,"return")
	check(steering.step(.04,false,0,0,0,.2)==0,"deadzone")
	check(is_equal_approx(steering.step(.525,false,0,0,0,.15),deg_to_rad(35)*pow(.5,1.4)),"stick curve")
	steering.step(0,false,0,0,0,.12)
	check(steering.step(-1,false,27,18,1,.2)<deg_to_rad(-15),"countersteer")
	run.call_deferred()

func run() -> void:
	var ground := StaticBody3D.new()
	var plane := CollisionShape3D.new()
	plane.shape = WorldBoundaryShape3D.new()
	ground.add_child(plane)
	root.add_child(ground)
	var car := Chassis.new()
	# Isolate free rolling from the chassis coast losses. Keep normal tire forces.
	car.drag_n_per_mps2 = 0
	car.rolling_coefficient = 0
	car.powertrain.overrun_nm = 0
	car.position.y = .5
	car.linear_velocity = Vector3.FORWARD * 16
	root.add_child(car)
	for i in 60:
		await physics_frame
	check(absf(car.linear_velocity.length()-16)<.05, "free rolling")
	car.steer_request = .42
	var max_use := 0.0
	for i in 120:
		await physics_frame
		if i == 50:
			car.spin_pulse()
		for w in car.wheels:
			max_use = maxf(max_use,w.tire.utilization)
	print("Turn x %.2f m yaw %.2f deg speed %.2f peak utilization %.4f" % [car.position.x,car.rotation_degrees.y,car.linear_velocity.length(),max_use])
	check(car.position.x < -1 and car.rotation.y > .1, "turn left")
	check(max_use <= 1.0001 and max_use > .9, "combined force budget")
	car.steer_request = 0
	car.global_transform = Transform3D(Basis.IDENTITY,Vector3.UP*.5)
	car.reset_motion()
	for i in 120:
		await physics_frame
	check(car.linear_velocity.length()<.01,"reset after hard turn")
	car.free()
	car = Chassis.new()
	car.position.y = .5
	root.add_child(car)
	car.linear_velocity = Vector3.RIGHT*.2
	for i in 360:
		await physics_frame
	print("Residual speed ",car.linear_velocity.length()," spin ",car.wheels[0].tire.omega)
	check(car.linear_velocity.length()<.01 and absf(car.wheels[0].tire.omega)<.05,"low speed settle")
	car.free()
	ground.free()
	print("Tire failures: ", failures)
	quit(failures)
