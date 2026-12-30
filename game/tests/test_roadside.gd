extends SceneTree

var failures := 0

func expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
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
