extends RefCounted

# Assemble one vertex-coloured surface per species for MultiMesh.
var surface := SurfaceTool.new()

func _init() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func part(mesh: PrimitiveMesh, at: Vector3, size: Vector3, tint: Color, tilt := 0.0) -> void:
	var arrays := mesh.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var turn := Basis(Vector3.BACK, tilt)
	surface.set_color(tint)
	for i in indices:
		surface.set_normal(turn * (normals[i] / size).normalized())
		surface.add_vertex(at + turn * (vertices[i] * size))

func build(kind: String) -> Mesh:
	var wood := Color("503932")
	var leaf := Color("38301a")
	var gold := Color("eba347")
	var stem := CylinderMesh.new()
	stem.radial_segments = 7
	stem.rings = 0
	stem.top_radius = 0.32
	match kind:
		"Oak":
			part(stem, Vector3(0, 1.7, 0), Vector3(1, 2.1, 1), wood, -0.09)
			for side in [-1.0, 1.0]:
				part(stem, Vector3(side * 1.05, 3.1, 0), Vector3(0.56, 1.55, 0.56), wood, -side * 0.83)
			var crown := SphereMesh.new()
			crown.radial_segments = 9
			crown.rings = 4
			for i in 7:
				var angle := i * TAU / 7
				var pos := Vector3(2.35 * cos(angle), 4.6 + 0.48 * sin(3 * angle), 1.8 * sin(angle))
				part(crown, pos, Vector3(4.7, 1.55, 4.2), leaf.lerp(gold, 0.09 * (i % 3)))
			for i in 13:
				var angle := i * TAU / 13
				var pos := Vector3(3.45 * cos(angle), 5.1 + 0.7 * sin(5 * angle), 2.85 * sin(angle))
				part(crown, pos, Vector3(2.7, 1.2, 2.5), leaf.lerp(gold, 0.07 * (i % 4)))
			part(crown, Vector3(0.25, 5.8, 0), Vector3(5.9, 1.85, 5.3), leaf.lerp(gold, 0.12))
		"Brush":
			stem.top_radius = 0
			stem.radial_segments = 4
			for i in 7:
				var tilt := (i - 3) * 0.22
				var pos := Vector3(-tilt * 0.6, 0.24, sin(i * 2.5) * 0.28)
				part(stem, pos, Vector3(0.22, 0.36 + 0.13 * cos(i), 0.23), leaf.lerp(gold, 0.63 + (i % 3) * 0.18), tilt)
		"Fence", "Support":
			part(BoxMesh.new(), Vector3.ZERO, Vector3(0.16, 1, 0.16), wood)
	surface.index()
	return surface.commit()

func rail(a: Vector3, b: Vector3) -> void:
	var strip := [Vector2(-0.16, 0), Vector2(-0.08, 0.07), Vector2(0, 0),
			Vector2(0.08, 0.07), Vector2(0.16, 0)]
	var outward := (b - a).cross(Vector3.UP).normalized()
	for i in range(1, strip.size()):
		var lo: Vector3 = Vector3.UP * strip[i-1].x + outward * strip[i-1].y
		var hi: Vector3 = Vector3.UP * strip[i].x + outward * strip[i].y
		var normal := (b - a).cross(hi - lo).normalized()
		surface.set_color(Color("ffdb91").lerp(Color("503932"), 0.34))
		surface.set_normal(normal)
		for vertex in [a + lo, b + lo, a + hi, a + hi, b + lo, b + hi]:
			surface.add_vertex(vertex)
