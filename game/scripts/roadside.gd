extends Node3D

const Model = preload("res://scripts/roadside_mesh.gd")
const TILE := 192.0
var batches := {}
var material := ShaderMaterial.new()
var grass_material: ShaderMaterial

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
	# Grass tufts line the whole corridor and the gravel apron surface itself
	# comes from GravelShoulder. No fence/marker posts or gravel scatter
	# rocks are placed along the road.
	scatter(car.centerline, height)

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

func set_last_light(value: bool) -> void:
	material.set_shader_parameter("last_light", value)
	grass_material.set_shader_parameter("last_light", value)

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
