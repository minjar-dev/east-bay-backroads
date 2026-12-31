extends SceneTree

# Audit the rendered mesh, including both ends and every interpolated row.
const ArcadeCar := preload("res://scripts/car.gd")
const MAX_OUTER_OVERLAP := 0.05
const SITE_SEPARATION := 200.0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://scenes/main.tscn").instantiate()
	world.show_roadside = false
	world.start_arcade = true
	root.add_child(world)
	var car := world.get_node("car") as ArcadeCar
	var road := world.get_node("road").find_children("*", "MeshInstance3D")[0] as MeshInstance3D
	var apron := world.get_node("GravelShoulder") as MeshInstance3D
	var arrays := apron.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var inner := {}
	var sites: Array[Vector2] = []
	var outer_count := 0
	var previous_outer := Vector3.ZERO
	var previous_station := -1.0
	var least_midpoint_overlap := INF
	var cap_counts := Vector2i.ZERO
	var least_overlap := INF
	var failures := apron.get_child_count()
	var worst_overlap := 0.0
	for i in vertices.size():
		var vertex := apron.to_global(vertices[i])
		if is_zero_approx(uv[i].y):
			inner[cell(vertex)] = true
			var terrain := car.sample_terrain_height(vertex.x, vertex.z, true, 0.0)
			sites.append(Vector2(uv[i].x, vertex.y - terrain))
		elif is_equal_approx(uv[i].y, 1.0):
			outer_count += 1
			var terrain := car.sample_terrain_height(vertex.x, vertex.z, true, 0.0)
			var overlap := terrain - vertex.y
			if uv[i].x > previous_station and previous_station >= 0.0:
				var midpoint := previous_outer.lerp(vertex, 0.5)
				var ground := car.sample_terrain_height(midpoint.x, midpoint.z, true, 0.0)
				least_midpoint_overlap = minf(least_midpoint_overlap, ground - midpoint.y)
				failures += int(midpoint.y > ground)
			previous_outer = vertex
			previous_station = uv[i].x
			worst_overlap = maxf(worst_overlap, absf(overlap))
			failures += int(overlap < 0.0 or overlap > MAX_OUTER_OVERLAP)
			least_overlap = minf(least_overlap, overlap)
		elif is_equal_approx(uv[i].y, -1.0):
			var ground := car.sample_terrain_height(vertex.x, vertex.z, true, 0.0)
			failures += int(vertex.y >= ground)
			cap_counts[int(uv[i].x > 0.0)] += 1

	var road_vertices: PackedVector3Array = road.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for vertex in road_vertices:
		failures += int(not inner.has(cell(road.to_global(vertex))))
	failures += int(outer_count < road_vertices.size())
	failures += int(cap_counts.x < 2 or cap_counts.y < 2)
	print("Apron joins %d asphalt vertices; %d outer vertices, overlap %.4f–%.4f m, end cap base vertices %s, failures %d" % [
		road_vertices.size(), outer_count, least_overlap, worst_overlap, cap_counts, failures])

	print("Outer chord midpoint minimum overlap %.4f m" % least_midpoint_overlap)
	sites.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y > b.y)
	var selected: Array[float] = []
	for candidate in sites:
		if selected.any(func(distance: float) -> bool: return absf(distance - candidate.x) < SITE_SEPARATION):
			continue
		selected.append(candidate.x)
		var distance := 0.0
		var station := 0
		while station + 2 < car.centerline.size() and distance < candidate.x:
			distance += car.centerline[station].distance_to(car.centerline[station + 1])
			station += 1
		print("Worst site %d: station %d, chainage %.1f m, asphalt drop %.3f m" % [
			selected.size(), station, candidate.x, candidate.y])
		if selected.size() == 3:
			break
	quit(int(failures > 0))

func cell(point: Vector3) -> Vector3i:
	return Vector3i((point * 1000.0).round())
