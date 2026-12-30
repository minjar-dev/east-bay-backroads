extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://scenes/main.tscn").instantiate()
	world.show_roadside = false
	root.add_child(world)
	world._start_chassis()
	var car := world.get_node("car") as RigidBody3D
	car.set("tires_enabled",false) # Pure ballistic suspension fixture.
	var start := car.position
	var contacts := 0
	var total := 0
	for tick in 360:
		await physics_frame
		if tick == 120:
			car.apply_central_impulse(-car.basis.z * car.mass * 8)
		if tick >= 60:
			for wheel in car.get("wheels"):
				total += 1
				if wheel.load_n > 0:
					contacts += 1
	var travel := car.position.distance_to(start)
	print("Coast %.2f m, elevation delta %.3f m, loaded %d/%d" % [
			travel, car.position.y - start.y, contacts, total])
	var passed := travel > 10 and contacts > 0.9 * total and total > 0
	# Move sideways across the shoulder, then check support beyond the ribbon.
	var sideways := car.basis.x
	var before := car.position
	car.apply_central_impulse((sideways * 6 - car.linear_velocity) * car.mass)
	var terrain_hits := 0
	for tick in 180:
		await physics_frame
		if tick >= 150:
			for wheel in car.get("wheels"):
				if wheel.load_n > 0:
					terrain_hits += 1
	var offset := sideways.dot(car.position - before)
	print("Shoulder crossing %.2f m, loaded %d/120" % [offset, terrain_hits])
	quit(0 if passed and offset > 5 and terrain_hits > 100 else 1)
