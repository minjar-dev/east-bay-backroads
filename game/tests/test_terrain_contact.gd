extends SceneTree

# The terrain collider must follow both halves of the carved M1 grid.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://scenes/main.tscn").instantiate() as Node3D
	world.show_roadside = false
	world.start_arcade = true
	root.add_child(world)
	var car := world.get_node("car")
	var route: Array[Vector3] = car.centerline
	var nw: Vector2 = car.northwest
	var step: Vector2 = car.spacing
	var cols: int = car.grid_size.x
	var heights: PackedFloat32Array = car.heights
	world._start_chassis()
	await physics_frame
	await physics_frame
	var space := world.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = 1
	# A nearby bend can put an apron over these grid samples. Query the
	# heightmap beneath it so this still checks both grid triangles.
	var apron := world.get_node("terrain/ShoulderContact") as StaticBody3D
	query.exclude = [apron.get_rid()]
	var samples := 0
	var worst := 0.0
	for point in route:
		# Sample the hillside on both sides of the route, away from the ribbon.
		for offset: int in [-3, 3]:
			var col := floori((point.x - nw.x) / step.x) + offset
			var row := floori((nw.y - point.z) / step.y)
			var i := row * cols + col
			for t in [0.25, 0.75]:
				var x: float = nw.x + (col + t) * step.x
				var z: float = nw.y - (row + t) * step.y
				query.from = Vector3(x, 400, z)
				query.to = Vector3(x, -100, z)
				var hit := space.intersect_ray(query)
				if hit.is_empty():
					push_error("Missing terrain collision")
					quit(1)
					return
				if hit.collider.get_meta("surface") != "grass":
					continue
				var corner := i if t < 0.5 else i + cols + 1
				var y := heights[corner] * 0.5 + (heights[i+1] + heights[i+cols]) * 0.25
				worst = maxf(worst, absf(hit.position.y - y))
				samples += 1
	print("Terrain samples %d, worst height error %.5f m" % [samples, worst])
	quit(0 if samples > 1500 and worst < 0.02 else 1)
