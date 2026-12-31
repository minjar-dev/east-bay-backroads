extends SceneTree

const ROUTE_POINTS := 462
const ArcadeCar := preload("res://scripts/car.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://scenes/main.tscn").instantiate()
	world.start_arcade = true
	world.last_light = false
	root.add_child(world)
	var car := world.get_node("car") as ArcadeCar
	var apron := world.get_node_or_null("GravelShoulder") as MeshInstance3D
	if not check(apron != null and apron.mesh != null, "Main scene builds a gravel apron"):
		return
	if not check(apron.get_child_count() == 0, "Apron adds no collision"):
		return
	var road: MeshInstance3D = world.get_node("road").find_children("*", "MeshInstance3D")[0]
	var road_arrays := road.mesh.surface_get_arrays(0)
	var road_points: PackedVector3Array = road_arrays[Mesh.ARRAY_VERTEX]
	if not check(car.centerline.size() == ROUTE_POINTS and road_points.size() == 2 * ROUTE_POINTS,
			"Check uses the complete Carquinez–McEwen route"):
		return
	var arrays := apron.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var edges := {}
	for i in vertices.size():
		if is_zero_approx(uv[i].y):
			edges[cell(vertices[i])] = true
	for local_point in road_points:
		var point := road.to_global(local_point)
		if not check(edges.has(cell(point)), "Gravel reaches the imported asphalt edge at %s" % point):
			return

	var f4 := InputEventKey.new()
	f4.keycode = KEY_F4
	f4.pressed = true
	var roadside_grass: ShaderMaterial = world.get_node("Roadside").grass_material
	if not check(roadside_grass.get_shader_parameter("dry_grass"), "Roadside tufts use the warm grass material"):
		return
	for last_light in [true, false]:
		world._unhandled_key_input(f4)
		for material: ShaderMaterial in [apron.material_override, world.get_node("Grass").material, roadside_grass]:
			if not check(material.get_shader_parameter("last_light") == last_light,
					"F4 updates both gravel and grass materials"):
				return
	print("Verified 924 asphalt-edge vertices and both F4 transitions")
	quit()

func cell(point: Vector3) -> Vector2i:
	return Vector2i(roundi(point.x * 100), roundi(point.z * 100))

func check(passed: bool, message: String) -> bool:
	if not passed:
		push_error(message)
		quit(1)
	return passed
