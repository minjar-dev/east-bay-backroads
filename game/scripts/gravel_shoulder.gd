extends MeshInstance3D

const ArcadeCar := preload("res://scripts/car.gd")
const WIDTH := 1.25
const MAX_VISUAL_WIDTH := 8.0
const VISUAL_SLOPE := 0.5
const STATION_SPACING := 1.5
const ACROSS_STEPS := 4
const VISUAL_STEPS := 8
const END_STEPS := 6
const TERRAIN_CLEARANCE := 0.025
const TERRAIN_OVERLAP := 0.03
const RUNOUT_STEPS := 4
const RUNOUT_WIDTH := 3.0

var contact_shape: ConcavePolygonShape3D

func build(road: MeshInstance3D, car: ArcadeCar, cel: bool) -> void:
	if car.heights.is_empty() or car.centerline.size() < 2:
		return
	var road_arrays := road.mesh.surface_get_arrays(0)
	var road_vertices: PackedVector3Array = road_arrays[Mesh.ARRAY_VERTEX]
	var road_uv: PackedVector2Array = road_arrays[Mesh.ARRAY_TEX_UV]
	var last := car.centerline.size() - 1
	var road_transform := global_transform.affine_inverse() * road.global_transform
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	left.resize(last + 1)
	right.resize(last + 1)
	# The road exporter stores station fraction in U and the two edges in V.
	for i in road_vertices.size():
		var station := roundi(road_uv[i].x * last)
		if road_uv[i].y < 0.5:
			left[station] = road_transform * road_vertices[i]
		else:
			right[station] = road_transform * road_vertices[i]

	var distances := PackedFloat32Array([0.0])
	var steps := PackedInt32Array()
	for i in last:
		var length := car.centerline[i].distance_to(car.centerline[i + 1])
		var count := maxi(1, ceili(length / STATION_SPACING))
		distances.append(distances[i] + length)
		steps.append(count)

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left_rows := _build_visual_strip(surface, car, left, right, distances, steps, 0, false)
	var rows := _build_visual_strip(surface, car, right, left, distances, steps, left_rows, true)
	var cap_offset := rows * (VISUAL_STEPS + 1)
	cap_offset = _add_end_cap(surface, car, left[0], right[0], car.centerline[0] - car.centerline[1], 0.0, cap_offset)
	var vertex_count := _add_end_cap(surface, car, left[-1], right[-1], car.centerline[-1] - car.centerline[-2], distances[last], cap_offset)
	surface.generate_normals()
	mesh = surface.commit()

	# Follow the asphalt grade across the apron, then merge into the
	# heightmap beyond it. A heightmap cell is wider than the apron.
	var contact := SurfaceTool.new()
	contact.begin(Mesh.PRIMITIVE_TRIANGLES)
	var contact_rows := _build_contact_strip(contact, car, left, right, distances, steps, 0, false)
	_build_contact_strip(contact, car, right, left, distances, steps, contact_rows, true)
	contact_shape = contact.commit().create_trimesh_shape()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/gravel_shoulder.gdshader")
	material.set_shader_parameter("cel", cel)
	material.set_shader_parameter("route_length", distances[last])
	material.render_priority = -1  # Draw the ground fade before transparent grass.
	material_override = material
	print("Gravel shoulder: %.3f km, %.2f m contact width per side, %d vertices, %d triangles" % [
		distances[last] / 1000.0, WIDTH, vertex_count,
		mesh.surface_get_array_index_len(0) / 3])

func _build_contact_strip(surface: SurfaceTool, car: ArcadeCar, edge: PackedVector3Array,
		opposite: PackedVector3Array, distances: PackedFloat32Array, steps: PackedInt32Array,
		first_row: int, reverse_winding: bool) -> int:
	var row := first_row
	var columns := ACROSS_STEPS + RUNOUT_STEPS + 1
	for i in steps.size():
		for step in steps[i]:
			var t := float(step) / steps[i]
			var point := edge[i].lerp(edge[i + 1], t)
			var other := opposite[i].lerp(opposite[i + 1], t)
			_add_contact_row(surface, car, point, other, lerpf(distances[i], distances[i + 1], t), columns)
			_add_quad_indices(surface, row, columns, reverse_winding)
			row += 1
	_add_contact_row(surface, car, edge[-1], opposite[-1], distances[-1], columns)
	return row + 1

func _add_contact_row(surface: SurfaceTool, car: ArcadeCar, edge: Vector3, opposite: Vector3,
		distance: float, columns: int) -> void:
	var outward := Vector3(edge.x - opposite.x, 0.0, edge.z - opposite.z).normalized()
	for col in columns:
		var across := minf(float(col) / ACROSS_STEPS, 1.0)
		var runout := maxf(float(col - ACROSS_STEPS) / RUNOUT_STEPS, 0.0)
		var point := edge + outward * (WIDTH * across + RUNOUT_WIDTH * runout)
		if runout > 0.0:
			var ground := car.sample_terrain_height(point.x, point.z, true)
			point.y = lerpf(edge.y, ground - 0.03, smoothstep(0.0, 1.0, runout))
		surface.set_uv(Vector2(distance, across))
		surface.add_vertex(point)

func _build_visual_strip(surface: SurfaceTool, car: ArcadeCar, edge: PackedVector3Array,
		opposite: PackedVector3Array, distances: PackedFloat32Array, steps: PackedInt32Array,
		row: int, reverse_winding: bool) -> int:
	var columns := VISUAL_STEPS + 1
	var previous := PackedVector3Array()
	var previous_distance := 0.0
	for i in edge.size():
		var count := steps[i] if i < steps.size() else 1
		for step in count:
			var t := float(step) / count
			var next := mini(i + 1, edge.size() - 1)
			var point := edge[i].lerp(edge[next], t)
			var other := opposite[i].lerp(opposite[next], t)
			var outward := Vector3(point.x - other.x, 0.0, point.z - other.z).normalized()
			var current := _visual_profile(car, point, outward)
			var distance := lerpf(distances[i], distances[next], t)
			if not previous.is_empty():
				for cut in _terrain_cuts(car, previous, current):
					var profile := PackedVector3Array()
					var inner := previous[0].lerp(current[0], cut)
					var drop := inner.y - car.sample_terrain_height(inner.x, inner.z, true, 0.0)
					profile.append(inner)
					for col in range(1, columns):
						var vertex := previous[col].lerp(current[col], cut)
						profile.append(_fit_to_terrain(car, vertex, drop, float(col) / VISUAL_STEPS))
					_add_quad_indices(surface, row - 1, columns, reverse_winding)
					_add_visual_row(surface, profile, lerpf(previous_distance, distance, cut))
					row += 1
				_add_quad_indices(surface, row - 1, columns, reverse_winding)
			_add_visual_row(surface, current, distance)
			row += 1
			previous = current
			previous_distance = distance
	return row

func _terrain_cuts(car: ArcadeCar, previous: PackedVector3Array,
		current: PackedVector3Array) -> PackedFloat32Array:
	var cuts := PackedFloat32Array()
	# Split the feather and buried rim at grid and NE–SW triangle edges.
	for col in [VISUAL_STEPS - 2, VISUAL_STEPS - 1, VISUAL_STEPS]:
		var a := Vector2(previous[col].x - car.northwest.x, car.northwest.y - previous[col].z) / car.spacing
		var b := Vector2(current[col].x - car.northwest.x, car.northwest.y - current[col].z) / car.spacing
		_add_grid_cuts(cuts, a.x, b.x)
		_add_grid_cuts(cuts, a.y, b.y)
		_add_grid_cuts(cuts, a.x + a.y, b.x + b.y)
	cuts.sort()
	var unique := PackedFloat32Array()
	for cut in cuts:
		if unique.is_empty() or cut - unique[-1] > 0.0001:
			unique.append(cut)
	return unique

func _add_grid_cuts(cuts: PackedFloat32Array, a: float, b: float) -> void:
	for line in range(floori(minf(a, b)) + 1, ceili(maxf(a, b))):
		var t := inverse_lerp(a, b, line)
		if t > 0.0001 and t < 0.9999:
			cuts.append(t)

func _add_visual_row(surface: SurfaceTool, points: PackedVector3Array, distance: float) -> void:
	for col in points.size():
		surface.set_uv(Vector2(distance, float(col) / VISUAL_STEPS))
		surface.add_vertex(points[col])

func _visual_profile(car: ArcadeCar, edge: Vector3, outward: Vector3) -> PackedVector3Array:
	var edge_ground := car.sample_terrain_height(edge.x, edge.z, true, 0.0)
	var drop := edge.y - edge_ground
	var near := edge + outward * WIDTH
	var near_ground := car.sample_terrain_height(near.x, near.z, true, 0.0)
	var width := clampf(maxf(drop, edge.y - near_ground) / VISUAL_SLOPE, WIDTH, MAX_VISUAL_WIDTH)
	var points := PackedVector3Array()
	for col in VISUAL_STEPS + 1:
		var across := float(col) / VISUAL_STEPS
		var point := edge + outward * width * across
		if col > 0:
			point = _fit_to_terrain(car, point, drop, across)
		points.append(point)
	return points

func _fit_to_terrain(car: ArcadeCar, point: Vector3, drop: float, across: float) -> Vector3:
	var ground := car.sample_terrain_height(point.x, point.z, true, 0.0)
	var join := smoothstep(0.0, 0.70, across)
	var clearance := lerpf(TERRAIN_CLEARANCE, -TERRAIN_OVERLAP, smoothstep(0.75, 1.0, across))
	point.y = ground + (1.0 - join) * drop + smoothstep(0.0, 0.2, across) * clearance
	return point

func _add_end_cap(surface: SurfaceTool, car: ArcadeCar, left: Vector3,
		right: Vector3, outward: Vector3, distance: float, offset: int) -> int:
	var axis := right - left
	axis.y = 0.0
	axis = axis.normalized()
	var left_profile := _visual_profile(car, left, -axis)
	var rim := PackedVector3Array()
	for i in range(VISUAL_STEPS, 0, -1):
		rim.append(left_profile[i])
	for i in VISUAL_STEPS:
		rim.append(left.lerp(right, float(i) / VISUAL_STEPS))
	rim.append_array(_visual_profile(car, right, axis))
	var columns := END_STEPS + 1
	var forward := outward.slide(Vector3.UP).normalized()
	for i in rim.size():
		var top := rim[i]
		var ground := car.sample_terrain_height(top.x, top.z, true, 0.0)
		var drop := top.y - ground
		var runout := clampf(drop / VISUAL_SLOPE, WIDTH, MAX_VISUAL_WIDTH)
		for col in columns:
			var across := float(col) / END_STEPS
			var point := top + forward * runout * across
			if col > 0:
				point = _fit_to_terrain(car, point, drop, across)
			surface.set_uv(Vector2(distance, -maxf(0.001, across)))
			surface.add_vertex(point)
		if i < rim.size() - 1:
			for col in END_STEPS:
				var a := offset + columns * i + col
				for index in [a, a + 1, a + columns, a + 1, a + columns + 1, a + columns]:
					surface.add_index(index)
	return offset + columns * rim.size()

func _add_quad_indices(surface: SurfaceTool, row: int, columns: int, reverse_winding: bool) -> void:
	for col in columns - 1:
		var a := row * columns + col
		var b := a + 1
		var c := a + columns
		var d := c + 1
		var indices := [a, b, c, b, d, c] if reverse_winding else [a, c, b, b, c, d]
		for index: int in indices:
			surface.add_index(index)
