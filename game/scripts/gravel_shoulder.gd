extends MeshInstance3D

const ArcadeCar := preload("res://scripts/car.gd")
const WIDTH := 1.25
const STATION_SPACING := 1.5
const ACROSS_STEPS := 4
const TERRAIN_CLEARANCE := 0.04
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
	var stations := 1
	for i in last:
		var length := car.centerline[i].distance_to(car.centerline[i + 1])
		var count := maxi(1, ceili(length / STATION_SPACING))
		distances.append(distances[i] + length)
		steps.append(count)
		stations += count

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_strip(surface, car, left, right, distances, steps, 0, false)
	_build_strip(surface, car, right, left, distances, steps, stations, true)
	surface.generate_normals()
	mesh = surface.commit()

	# Follow the asphalt grade across the apron, then merge into the
	# heightmap beyond it. A heightmap cell is wider than the apron.
	var contact := SurfaceTool.new()
	contact.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_strip(contact, car, left, right, distances, steps, 0, false, true)
	_build_strip(contact, car, right, left, distances, steps, stations, true, true)
	contact_shape = contact.commit().create_trimesh_shape()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/gravel_shoulder.gdshader")
	material.set_shader_parameter("cel", cel)
	material.set_shader_parameter("route_length", distances[last])
	material.render_priority = -1  # Draw the ground fade before transparent grass.
	material_override = material
	print("Gravel shoulder: %.3f km, two %.2f m sides, %d vertices, %d triangles" % [
		distances[last] / 1000.0, WIDTH, 2 * stations * (ACROSS_STEPS + 1),
		4 * (stations - 1) * ACROSS_STEPS])

func _build_strip(surface: SurfaceTool, car: ArcadeCar, edge: PackedVector3Array,
		opposite: PackedVector3Array, distances: PackedFloat32Array, steps: PackedInt32Array,
		first_row: int, reverse_winding: bool, contact := false) -> void:
	var row := first_row
	var columns := ACROSS_STEPS + 1 + (RUNOUT_STEPS if contact else 0)
	for i in steps.size():
		for step in steps[i]:
			var t := float(step) / steps[i]
			var point := edge[i].lerp(edge[i + 1], t)
			var other := opposite[i].lerp(opposite[i + 1], t)
			_add_row(surface, car, point, other, lerpf(distances[i], distances[i + 1], t), columns, contact)
			_add_quad_indices(surface, row, columns, reverse_winding)
			row += 1
	_add_row(surface, car, edge[-1], opposite[-1], distances[-1], columns, contact)

func _add_row(surface: SurfaceTool, car: ArcadeCar, edge: Vector3, opposite: Vector3,
		distance: float, columns: int, contact: bool) -> void:
	var outward := Vector3(edge.x - opposite.x, 0.0, edge.z - opposite.z).normalized()
	for col in columns:
		var across := minf(float(col) / ACROSS_STEPS, 1.0)
		var runout := maxf(float(col - ACROSS_STEPS) / RUNOUT_STEPS, 0.0)
		var point := edge + outward * (WIDTH * across + RUNOUT_WIDTH * runout)
		if runout > 0.0:
			var ground := car.sample_terrain_height(point.x, point.z, true)
			# Finish below the terrain face so the two surfaces overlap.
			point.y = lerpf(edge.y, ground - 0.03, smoothstep(0.0, 1.0, runout))
		elif not contact and col > 0:
			var ground := car.sample_terrain_height(point.x, point.z, true)
			point.y = maxf(edge.y, ground) + TERRAIN_CLEARANCE * (1.0 - across)
		surface.set_uv(Vector2(distance, across))
		surface.add_vertex(point)

func _add_quad_indices(surface: SurfaceTool, row: int, columns: int, reverse_winding: bool) -> void:
	for col in columns - 1:
		var a := row * columns + col
		var b := a + 1
		var c := a + columns
		var d := c + 1
		var indices := [a, b, c, b, d, c] if reverse_winding else [a, c, b, b, c, d]
		for index: int in indices:
			surface.add_index(index)
