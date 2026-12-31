extends SceneTree

const Chassis := preload("res://scripts/chassis.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var car := Chassis.new()
	root.add_child(car)
	# Straight 20 m route along X at the origin; 7 m asphalt (half_width 3.5 m).
	car.set_route([Vector3(-10, 0, 0), Vector3(10, 0, 0)], 3.5)
	var ground := StaticBody3D.new()
	ground.set_meta("surface", "grass")
	root.add_child(ground)
	var failures := 0
	# Edge at 3.5 m from centerline; apron extends 1.25 m to 4.75 m.
	var gravel_points := [3.75, 4.15, 4.50, 4.74]
	for d in gravel_points:
		var s := car.surface_at(ground, Vector3(0, 0, d))
		if s != "gravel":
			push_error("Apron at %.2f m: expected gravel, got %s" % [d, s])
			failures += 1
		else:
			print("Apron %.2f m -> %s" % [d, s])
	# Beyond the apron (4.75 m+) is grass.
	var grass_points := [4.76, 5.00, 6.00]
	for d in grass_points:
		var s := car.surface_at(ground, Vector3(0, 0, d))
		if s != "grass":
			push_error("Beyond apron at %.2f m: expected grass, got %s" % [d, s])
			failures += 1
		else:
			print("Beyond %.2f m -> %s" % [d, s])
	# Non-grass material passes through unchanged.
	var asphalt := StaticBody3D.new()
	asphalt.set_meta("surface", "asphalt")
	if car.surface_at(asphalt, Vector3(0, 0, 2.0)) != "asphalt":
		push_error("Asphalt surface should pass through unchanged")
		failures += 1
	asphalt.free()
	print("Gravel apron failures: ", failures)
	quit(failures)
