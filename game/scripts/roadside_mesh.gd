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

func limb(a: Vector3, b: Vector3, radius: float, taper: float) -> void:
	var axis := (b - a).normalized()
	if a.y > 0:
		a -= axis * radius * 0.6
	b += axis * taper * 0.6
	var across := axis.cross(Vector3.BACK).normalized()
	var depth := axis.cross(across)
	for i in 7:
		var angle := i * TAU / 7
		var n := across * cos(angle) + depth * sin(angle)
		var m := n.rotated(axis, TAU / 7)
		surface.set_normal((n + m).normalized())
		surface.set_color(Color("503932").lerp(Color("eba347"), 0.08 * (i % 3)))
		for p in [a+n*radius, b+n*taper, a+m*radius, a+m*radius, b+n*taper, b+m*taper]:
			surface.add_vertex(p)

func oak() -> void:
	var fork := Vector3(0.32, 2.15, -0.12)
	var knee := Vector3(-0.14, 0.85, 0.04)
	limb(Vector3(0, -0.6, 0), knee, 0.73, 0.48)
	limb(knee, fork, 0.5, 0.38)
	var crown := SphereMesh.new()
	crown.radial_segments = 7
	crown.rings = 3
	var rng := RandomNumberGenerator.new()
	rng.seed = 93
	# Uneven branch tips leave sky visible through the lower crown.
	var tips: Array[Vector3] = [
		Vector3(-3.25, 3.65, 0.55), Vector3(-1.85, 4.1, -2.3),
		Vector3(0.45, 5.15, -2.45), Vector3(2.95, 4.65, -0.8),
		Vector3(2.4, 3.75, 1.9), Vector3(-0.95, 4.55, 2.6),
		Vector3(-1.25, 5.5, -0.25), Vector3(0.95, 5.95, 0.5)]
	for i in tips.size():
		var tip := tips[i]
		var bend := fork.lerp(tip, 0.47) + Vector3(0.26 * sin(i), -0.36, 0.21 * cos(i))
		var elbow := bend.lerp(tip, 0.55) + Vector3(-0.22, 0.32, 0.12)
		limb(fork, bend, 0.26, 0.19)
		limb(bend, elbow, 0.2, 0.13)
		limb(elbow, tip, 0.14, 0.07)
		var leaf := Color("38301a")
		var gold := Color("eba347")
		part(crown, tip, Vector3(3.25, 1.34, 3.0), leaf.lerp(gold, 0.035 * (i % 4)))
		for j in 7:
			var angle := j * TAU / 7 + i
			var offset := Vector3(cos(angle), rng.randf_range(-0.42, 0.86), sin(angle))
			var size := rng.randf_range(0.49, 0.82)
			var tint := leaf.lerp(gold, 0.1 + 0.16 * offset.y)
			part(crown, tip + offset * 0.89, Vector3(2, 1.18, 1.8) * size, tint, sin(angle) * 0.35)

func grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 371
	for i in 22:
		var angle := i * 2.4
		var dir := Vector3(cos(angle), 0, sin(angle))
		var width := dir.cross(Vector3.UP) * rng.randf_range(0.045, 0.095)
		var root := dir * rng.randf_range(0.03, 0.24) - Vector3.UP * 0.27
		var rise := Vector3.UP * rng.randf_range(0.61, 1.07)
		var lean := dir * rng.randf_range(0.18, 0.55) + Vector3.RIGHT * 0.12
		var mid := root + rise * 0.64 + lean * 0.26
		var tip := root + rise + lean
		var straw := Color("eba347").lerp(Color("ffdb91"), rng.randf())
		surface.set_normal((dir * 0.48 + Vector3.UP).normalized())
		for p in [root-width, mid-width*0.65, root+width, root+width, mid-width*0.65, mid+width*0.65, mid-width*0.65, tip, mid+width*0.65]:
			surface.set_color(Color("503932").lerp(straw, smoothstep(-0.22, tip.y * 0.7, p.y)))
			surface.add_vertex(p)

func gravel() -> void:
	# A small, sparse cluster of gravel rocks at the apron's feathered edge.
	var rng := RandomNumberGenerator.new()
	rng.seed = 219
	for i in 8:
		var offset := Vector3(rng.randf_range(-0.16, 0.16), 0.0, rng.randf_range(-0.16, 0.16))
		var size := rng.randf_range(0.05, 0.13)
		var tilt := rng.randf_range(0.0, TAU)
		var tint := Color("6b5b4b").lerp(Color("8b7a66"), rng.randf() * 0.35)
		part(BoxMesh.new(), offset, Vector3.ONE * size, tint, tilt)

func build(kind: String) -> Mesh:
	match kind:
		"Oak":
			oak()
		"Brush":
			grass()
		"Gravel":
			gravel()
		"Fence", "Support":
			part(BoxMesh.new(), Vector3.ZERO, Vector3(0.16, 1, 0.16), Color("503932"))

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
