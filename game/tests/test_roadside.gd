extends SceneTree

var failures := 0

func expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	run.call_deferred()

func check_mesh(kind: String, limit: float) -> void:
	var mesh := preload("res://scripts/roadside_mesh.gd").new().build(kind)
	var arrays := mesh.surface_get_arrays(0)
	var radius := 0.0
	for p: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		radius = maxf(radius, Vector2(p.x, p.z).length())
	print(kind, " radius ", radius, " m, triangles ", arrays[Mesh.ARRAY_INDEX].size() / 3)
	expect(radius > 0 and radius <= limit, kind + " exceeds reserved radius")

func check_patches(tufts: Array) -> void:
	var cells := {}
	for t: Transform3D in tufts:
		var p := Vector2(t.origin.x, t.origin.z)
		var cell := Vector2i((p / 1.5).floor())
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(p)
	var paired := 0
	for cell: Vector2i in cells:
		for p: Vector2 in cells[cell]:
			if has_neighbor(p, cell, cells):
				paired += 1
	print("Tufts with a neighbor within 1.5 m: ", paired, "/", tufts.size())
	expect(paired >= 0.7 * tufts.size(), "grass too isolated")

func has_neighbor(p: Vector2, cell: Vector2i, cells: Dictionary) -> bool:
	for x in range(-1, 2):
		for y in range(-1, 2):
			for q: Vector2 in cells.get(cell + Vector2i(x, y), []):
				if p != q and p.distance_squared_to(q) <= 2.25:
					return true
	return false

func run() -> void:
	check_mesh("Oak", 5)
	check_mesh("Brush", 1)
	var rules := preload("res://scripts/roadside.gd").new()
	var edge := Vector3(0, 10, 0)
	var bank := func(x: float, _z: float): return 7.4 if x >= 8 else 7.5
	expect(rules.drops(edge, Vector3.RIGHT, bank), "8 m inclusive")
	expect(not rules.drops(edge, Vector3.LEFT, bank), "opposite side and exact threshold")
	expect(not rules.drops(edge, Vector3.RIGHT, func(x, _z): return 0 if x > 8 else 10), "beyond reach")
	expect(rules.drops(edge, Vector3.RIGHT, func(x, _z): return 7 if x == 3 else 10), "interior dip")
	for oak in [true, false]:
		var base := rules.density(oak, 50, 0)
		expect(base > rules.density(oak, 50, 0.6), "slope")
		expect(base > rules.density(oak, 200, 0), "elevation")
		expect(rules.density(oak, -1, 0) == 0, "water")
	var headless := DisplayServer.get_name() == "headless"
	var world := preload("res://scenes/main.tscn").instantiate()
	world.set("show_roadside", not headless)
	world.start_arcade = true
	root.add_child(world)
	var road: Array[Vector3] = world.get_node("car").centerline
	var transforms := {}
	# Dummy rendering returns identity for MultiMesh readback.
	if headless:
		rules.generate(world.get_node("car"))
		for kind in rules.batches:
			transforms[kind] = []
			for tile in rules.batches[kind].values():
				transforms[kind].append_array(tile)
	else:
		for batch in world.get_node("Roadside").get_children():
			if batch is MultiMeshInstance3D:
				var species: String = batch.get_meta("kind")
				if not transforms.has(species):
					transforms[species] = []
				for j in batch.multimesh.instance_count:
					transforms[species].append(batch.multimesh.get_instance_transform(j))
	rules.free()
	check_patches(transforms["Brush"])
	var min_clearance := INF
	var counts := {}
	for kind in transforms:
		counts[kind] = transforms[kind].size()
		for t: Transform3D in transforms[kind]:
			var p := Vector2(t.origin.x, t.origin.z)
			var nearest := INF
			var segment := -1
			for i in range(1, road.size()):
				var a := Vector2(road[i-1].x, road[i-1].z)
				var b := Vector2(road[i].x, road[i].z)
				var d := p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, a, b))
				if d < nearest:
					nearest = d
					segment = i - 1
			if kind in ["Support", "Fence"]:
				expect(sqrt(nearest) >= 3.8, "post on pavement")
			if kind == "Fence":
				expect(segment >= 323, "fence before McEwen")
			elif kind in ["Oak", "Brush"]:
				var radius := (5.0 if kind == "Oak" else 1.0) * t.basis.x.length()
				min_clearance = minf(min_clearance, sqrt(nearest) - radius)
	for kind in ["Oak", "Brush", "Fence", "Support"]:
		expect(counts.get(kind, 0) > 0, kind)
	expect(min_clearance >= 6 and min_clearance < INF, "corridor")
	print("Roadside ", counts, " min clearance ", min_clearance, " m, failures ", failures)
	quit(failures)
