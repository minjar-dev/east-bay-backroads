extends SceneTree

const Chassis := preload("res://scripts/chassis.gd")
func _initialize() -> void:
	run.call_deferred()

func press(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)

func run() -> void:
	var world := preload("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	for i in 120:
		await physics_frame
	var car := world.get_node("car") as Chassis
	var start := car.position
	var start_pose := car.global_transform
	var seen := {}
	var mixed := false
	var peak := 0.0
	for tick in 420:
		await physics_frame
		if tick in [0,30,60]:
			car.apply_central_impulse(-car.global_basis.z * car.mass * 5.0)
			for w in car.wheels:
				w.tire.omega += 5.0/Chassis.Coupe.R
		if tick == 90:
			press(KEY_D,true)
		if tick == 120:
			press(KEY_T,true)
		if tick == 125:
			press(KEY_T,false)
		if tick == 180:
			press(KEY_D,false)
		var surfaces := {}
		for w in car.wheels:
			seen[w.tire.surface] = true
			surfaces[w.tire.surface] = true
			peak = maxf(peak,w.tire.utilization)
		if surfaces.has("gravel") and surfaces.has("asphalt"):
			mixed = true
	var distance := car.position.distance_to(start)
	# Deliberately sample both sides of the ribbon edge; trajectory changes
	# must not make the route's split-grip classification accidental.
	var road_sample := StaticBody3D.new()
	road_sample.set_meta("surface", "asphalt")
	var terrain_sample := StaticBody3D.new()
	terrain_sample.set_meta("surface", "grass")
	var center := start_pose.origin
	var shoulder := center + start_pose.basis.x * (car.half_width + .5)
	mixed = car.surface_at(road_sample, center) == "asphalt" and \
			car.surface_at(terrain_sample, shoulder) == "gravel"
	road_sample.free()
	terrain_sample.free()
	print("Travel %.2f m, surfaces %s, split grip %s, peak %.3f" % [distance,seen,mixed,peak])
	press(KEY_R,true)
	for tick in 60:
		await physics_frame
	press(KEY_R,false)
	print("Reset error ",car.position.distance_to(start))
	quit(0 if distance>10 and seen.has("paint") and mixed and seen.has("grass") and peak <= 1.001 and car.position.distance_to(start)<.2 else 1)
