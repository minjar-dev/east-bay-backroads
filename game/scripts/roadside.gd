extends Node3D

const Model = preload("res://scripts/roadside_mesh.gd")
const TILE := 192.0
const JUNCTION := Vector2(-122.1921987, 38.0411522)
# Must match gravel_shoulder.WIDTH: apron half-width beyond the asphalt edge.
const APRON_WIDTH := 1.25
var batches := {}
var material := ShaderMaterial.new()
var grass_material: ShaderMaterial
var rails := Model.new()
var rail_length := 0.0

func drops(edge: Vector3, side: Vector3, height: Callable) -> bool:
	for distance in range(1, 9):
		var p := edge + side * distance
		if edge.y - float(height.call(p.x, p.z)) > 2.5:
			return true
	return false

func density(oak: bool, elevation: float, slope: float) -> float:
	if elevation <= 0:
		return 0
	var base := 0.43 if oak else 0.56
	return base * (1 - smoothstep(0.18, 0.78 if oak else 1.1, slope)) * (1 - 0.55 * smoothstep(80, 245, elevation))

func place(kind: String, p: Vector3, scale_by: Vector3, yaw := 0.0) -> void:
	var tile := Vector2i((Vector2(p.x, p.z) / TILE).floor())
	if not batches.has(kind):
		batches[kind] = {}
	if not batches[kind].has(tile):
		batches[kind][tile] = []
	batches[kind][tile].append(Transform3D(Basis(Vector3.UP, yaw).scaled(scale_by), p))

func build(car: CharacterBody3D, cel: bool) -> void:
	generate(car)
	upload(cel)

func generate(car: CharacterBody3D) -> void:
	if car.heights.is_empty() or car.centerline.size() < 2:
		return
	var height := func(x: float, z: float): return car.sample_terrain_height(x, z, true)
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/m1_elevated.geojson"))
	var coords: Array = route.features[0].geometry.coordinates
	var junction := coords.size()
	for i in coords.size():
		if Vector2(coords[i][0], coords[i][1]) == JUNCTION:
			junction = i
			break
	if junction == coords.size():
		push_warning("McEwen junction missing, omitting fence")
	barriers(car.centerline, car.road_half_width, height, junction)
	scatter(car.centerline, height)
	edge_scatter(car.centerline, car.road_half_width, height)

func upload(cel: bool) -> void:
	material.shader = preload("res://assets/roadside.gdshader")
	material.set_shader_parameter("cel", cel)
	if cel:
		var ink := ShaderMaterial.new()
		ink.shader = preload("res://assets/ink.gdshader")
		ink.set_shader_parameter("width_px", 2.5)
		material.next_pass = ink
	grass_material = material.duplicate() as ShaderMaterial
	grass_material.set_shader_parameter("dry_grass", true)
	if cel:
		var grass_ink := material.next_pass.duplicate() as ShaderMaterial
		grass_ink.set_shader_parameter("width_px", 1.25)
		grass_material.next_pass = grass_ink
	for kind in batches:
		var mesh := Model.new().build(kind)
		var count := 0
		for transforms in batches[kind].values():
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = transforms.size()
			for i in transforms.size():
				mm.set_instance_transform(i, transforms[i])
			var batch := MultiMeshInstance3D.new()
			batch.set_meta("kind", kind)
			batch.multimesh = mm
			batch.material_override = grass_material if kind == "Brush" else material
			batch.visibility_range_end = 450 if kind == "Brush" else 1550
			add_child(batch)
			count += mm.instance_count
		print(kind, " instances ", count)
	batches.clear()
	if rail_length > 0:
		var ribbon := MeshInstance3D.new()
		ribbon.mesh = rails.surface.commit()
		ribbon.material_override = material
		add_child(ribbon)
	print("Rail length %.1f m" % rail_length)

func set_last_light(value: bool) -> void:
	material.set_shader_parameter("last_light", value)
	grass_material.set_shader_parameter("last_light", value)

func clears_pavement(p: Vector3, path: Array[Vector3], width: float) -> bool:
	var point := Vector2(p.x, p.z)
	for i in range(1, path.size()):
		var a := Vector2(path[i-1].x, path[i-1].z)
		var b := Vector2(path[i].x, path[i].z)
		if point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b)) < width + 0.3:
			return false
	return true

func support(top: Vector3, height: Callable) -> void:
	var base := float(height.call(top.x, top.z)) - 0.15
	var h := top.y - base
	place("Support", top - Vector3.UP * h / 2, Vector3(1, h, 1))

func barriers(path: Array[Vector3], half_width: float, height: Callable, junction: int) -> void:
	var normals: Array[Vector3] = []
	for i in path.size():
		var tangent := path[mini(i+1, path.size()-1)] - path[maxi(i-1, 0)]
		normals.append(tangent.cross(Vector3.UP).normalized())
	for sign_side: int in [-1, 1]:
		var until_post := 0.0
		var previous := Vector3.ZERO
		var active := false
		var connected := false
		for i in range(path.size() - 1):
			var length := path[i].distance_to(path[i+1])
			var steps := ceili(length / 2.5)
			if i == junction:
				until_post = 5
			for j in steps + 1:
				var t := float(j) / steps
				var side := normals[i].lerp(normals[i+1], t).normalized() * sign_side
				var edge := path[i].lerp(path[i+1], t) + side * half_width
				var top := edge + side * 0.75 + Vector3.UP * 0.78
				var needed := drops(edge, side, height) and clears_pavement(top, path, half_width)
				if j > 0 and needed and active:
					if not connected:
						support(previous, height)
					support(top, height)
					rails.rail(previous, top)
					rail_length += previous.distance_to(top)
					connected = true
				elif j > 0:
					connected = false
				active = needed
				previous = top
				if i >= junction and sign_side == 1 and j < steps:
					if until_post < length / steps:
						var u := t + until_post / length
						var dir := normals[i].lerp(normals[i+1], u).normalized()
						var p := path[i].lerp(path[i+1], u) + dir * half_width
						if not drops(p, dir, height):
							p += dir * 2
							p.y = float(height.call(p.x, p.z)) + 0.52
							place("Fence", p, Vector3(1, 1.4, 1))
						until_post += 5
					until_post -= length / steps

func scatter(path: Array[Vector3], height: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4237
	var patch_rng := RandomNumberGenerator.new()
	patch_rng.seed = 251
	# Index segments by expanded bounds so bends and adjacent legs are included.
	for oak in [true, false]:
		var reach := 240.0 if oak else 32.0
		var step := 24.0 if oak else 4.0
		var cells := {}
		for i in range(1, path.size()):
			var a := Vector2(path[i-1].x, path[i-1].z)
			var b := Vector2(path[i].x, path[i].z)
			var bounds := Rect2(a, Vector2.ZERO).expand(b).grow(reach)
			var low := Vector2i((bounds.position / reach).floor())
			var high := Vector2i((bounds.end / reach).floor())
			for x in range(low.x, high.x+1):
				for y in range(low.y, high.y+1):
					var key := Vector2i(x,y)
					if not cells.has(key):
						cells[key] = []
					cells[key].append([a,b])
		for key in cells:
			for x in int(reach / step):
				for y in int(reach / step):
					var p := Vector2(key) * reach + Vector2(x + rng.randf(), y + rng.randf()) * step
					var size := candidate_size(p, oak, height, cells[key], reach, rng)
					if size <= 0:
						continue
					plant(p, oak, height, size, rng)
					if oak:
						continue
					# A separate stream preserves the original seed sites and oak rotations.
					var turn := patch_rng.randf() * TAU
					for neighbor in patch_rng.randi_range(4, 13):
						var offset := Vector2(patch_rng.randf_range(-1.85, 1.85), patch_rng.randf_range(-0.75, 0.75))
						var q := p + offset.rotated(turn)
						var tile := Vector2i((q / reach).floor())
						if not cells.has(tile):
							continue
						var scale_by := candidate_size(q, false, height, cells[tile], reach, patch_rng)
						if scale_by > 0:
							plant(q, false, height, scale_by, patch_rng)

func edge_scatter(path: Array[Vector3], half_width: float, height: Callable) -> void:
	# Sparse gravel rocks along the apron's feathered outer edge, tapering to
	# nothing at either route end. Kept off the pavement; grass on the edge
	# comes from the grass.gd corridor scatter.
	var rng := RandomNumberGenerator.new()
	rng.seed = 914
	var lateral := half_width + APRON_WIDTH
	var distances := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		distances.append(distances[i - 1] + path[i - 1].distance_to(path[i]))
	var total_length := distances[-1]
	for sign_side: int in [-1, 1]:
		for i in range(1, path.size()):
			var a := path[i - 1]
			var b := path[i]
			var length := a.distance_to(b)
			if length == 0:
				continue
			var tangent := (b - a).normalized()
			var side := tangent.cross(Vector3.UP).normalized() * sign_side
			var steps := maxi(1, ceili(length / 2.0))
			for j in steps:
				var t := float(j) / steps
				var station := distances[i - 1] + length * t
				var to_end := minf(station, total_length - station)
				var end_taper := clampf(to_end / 30.0, 0.0, 1.0)
				if end_taper <= 0.0 or rng.randf() > end_taper * 0.35:
					continue
				var p := a.lerp(b, t) + side * lateral
				p += side * rng.randf_range(-0.6, 0.6)
				p += tangent * rng.randf_range(-0.5, 0.5)
				if not clears_pavement(p, path, half_width):
					continue
				p.y = float(height.call(p.x, p.z)) + 0.02
				place("Gravel", p, Vector3.ONE * rng.randf_range(0.7, 1.1), rng.randf() * TAU)

func candidate_size(p: Vector2, oak: bool, height: Callable, segments: Array, reach: float, rng: RandomNumberGenerator) -> float:
	var h := float(height.call(p.x, p.y))
	var gradient := Vector2(float(height.call(p.x+2, p.y))-h, float(height.call(p.x, p.y+2))-h) / 2
	if rng.randf() >= density(oak, h, gradient.length()):
		return 0
	var size := rng.randf_range(0.75, 1.4)
	var distance := INF
	for pair in segments:
		distance = minf(distance, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pair[0], pair[1])))
	if distance > reach or distance < 6 + size * (5 if oak else 1):
		return 0
	return size

func plant(p: Vector2, oak: bool, height: Callable, size: float, rng: RandomNumberGenerator) -> void:
	var root := Vector3(p.x, height.call(p.x, p.y), p.y)
	place("Oak" if oak else "Brush", root, Vector3.ONE * size, rng.randf() * TAU)
