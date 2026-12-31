extends SceneTree

# Wheel contact height must be continuous across the road edge: the carved
# terrain under the apron matches road height, so a wheel rolling from asphalt
# onto the gravel apron never steps up or down.
const ArcadeCar := preload("res://scripts/car.gd")

# Lateral samples (m) from road center across the apron band (road half-width
# 3.5 m + apron 1.25 m = 4.75 m outer edge) and a little beyond.
const SAMPLE_DIST: Array[float] = [0.0, 0.5, 1.0, 2.0, 3.0, 3.5, 4.0, 4.5, 4.75]
# Max allowed height step between adjacent samples within the apron band.
const STEP_LIMIT := 0.02

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://scenes/main.tscn").instantiate() as Node3D
	world.show_roadside = false
	world.start_arcade = true
	root.add_child(world)
	var arcade := world.get_node("car") as ArcadeCar
	var centerline := arcade.centerline
	world._start_chassis()
	await physics_frame
	await physics_frame
	var space := world.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = 1
	var stations := [0, centerline.size() / 2, centerline.size() - 1]
	var worst_step := 0.0
	var failures := 0
	for s in stations:
		var p := centerline[s]
		var tangent := Vector3.ZERO
		if s > 0:
			tangent = (p - centerline[s - 1]).normalized()
		elif s < centerline.size() - 1:
			tangent = (centerline[s + 1] - p).normalized()
		if tangent == Vector3.ZERO:
			tangent = Vector3.FORWARD
		var side := tangent.cross(Vector3.UP).normalized()
		var prev_y := -1e9
		for d in SAMPLE_DIST:
			var sample := p + side * d
			query.from = Vector3(sample.x, 400.0, sample.z)
			query.to = Vector3(sample.x, -100.0, sample.z)
			var hit := space.intersect_ray(query)
			if hit.is_empty():
				push_error("No collision at station %d dist %.2f m" % [s, d])
				failures += 1
				continue
			var y: float = hit.position.y
			if prev_y > -1e8:
				var step := absf(y - prev_y)
				worst_step = maxf(worst_step, step)
				if step > STEP_LIMIT:
					push_error("Height step %.4f m at station %d dist %.2f m" % [step, s, d])
					failures += 1
			prev_y = y
	print("Wheel height worst step across apron band: %.4f m (limit %.2f m)" % [worst_step, STEP_LIMIT])
	quit(0 if failures == 0 and worst_step <= STEP_LIMIT else 1)
