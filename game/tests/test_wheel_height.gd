extends SceneTree

# Wheel contact height must be continuous across the road edge: the carved
# terrain under the apron matches road height, so a wheel rolling from asphalt
# onto the gravel apron never steps up or down.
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
	var road: MeshInstance3D = world.get_node("road").find_children("*", "MeshInstance3D")[0]
	var arrays := road.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var last := points.size() / 2 - 1
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	left.resize(last + 1)
	right.resize(last + 1)
	for i in points.size():
		var station := roundi(uv[i].x * last)
		if uv[i].y < 0.5:
			left[station] = road.to_global(points[i])
		else:
			right[station] = road.to_global(points[i])
	world._start_chassis()
	await physics_frame
	await physics_frame
	var space := world.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = 1
	var worst_step := 0.0
	var failures := 0
	for station: int in [0, last / 2 + 1, last]:
		var left_edge := left[station]
		var right_edge := right[station]
		# Test just inside the terminal cross-sections. A ray exactly on
		# the end of the asphalt mesh can miss it due to float rounding.
		if station == 0 or station == last:
			var neighbor := 1 if station == 0 else last - 1
			var along := (left[neighbor] + right[neighbor] - left_edge - right_edge) * 0.5
			var fraction := minf(0.5, 0.05 / along.length())
			left_edge = left_edge.lerp(left[neighbor], fraction)
			right_edge = right_edge.lerp(right[neighbor], fraction)
		var center := (left_edge + right_edge) * 0.5
		var lateral := right_edge - left_edge
		lateral.y = 0.0
		var side := lateral.normalized()
		for direction: int in [-1, 1]:
			var prev_y := center.y
			for distance in SAMPLE_DIST:
				var sample := center + side * (distance * direction)
				query.from = Vector3(sample.x, 400.0, sample.z)
				query.to = Vector3(sample.x, -100.0, sample.z)
				var hit := space.intersect_ray(query)
				if hit.is_empty():
					push_error("No collision at station %d dist %.2f m" % [station, distance * direction])
					failures += 1
					continue
				var height: float = hit.position.y
				var step := absf(height - prev_y)
				worst_step = maxf(worst_step, step)
				if step > STEP_LIMIT:
					push_error("Height step %.4f m at station %d dist %.2f m" % [step, station, distance * direction])
					failures += 1
				prev_y = height
	print("Wheel height worst step across apron band: %.4f m (limit %.2f m)" % [worst_step, STEP_LIMIT])
	quit(0 if failures == 0 and worst_step <= STEP_LIMIT else 1)
