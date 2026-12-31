extends MultiMeshInstance3D

const PUFFS := 64
const LIFE := .55
const STAGES := 9.0

class Puff:
	var age := 0.0
	var life := 0.0
	var birth_width := 0.0
	var growth := 0.0
	var width := 0.0
	var birth_opacity := 0.0
	var opacity := 0.0
	var gravel_dust := false
	var position := Vector3.ZERO
	var speed := Vector3.ZERO
	var normal := Vector3.UP
	var basis := Basis.IDENTITY

var puffs: Array[Puff] = []
var next_puff := 0
var live_count := 0
var mesh := MultiMesh.new()

func _ready() -> void:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://assets/cel_smoke_ink.gdshader")
	var fill := ShaderMaterial.new()
	fill.shader = preload("res://assets/cel_smoke.gdshader")
	fill.next_pass = ink
	mesh.mesh = _make_cluster(fill)
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.instance_count = PUFFS
	mesh.visible_instance_count = 0
	multimesh = mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in PUFFS:
		puffs.append(Puff.new())
		mesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))

func emit(point: Vector3, outward: Vector3, normal: Vector3, drift: Vector3,
		density: float, smoke_scale: float, gravel_dust := false) -> void:
	var i := next_puff
	next_puff = (i + 1) % PUFFS
	var puff := puffs[i]
	if puff.opacity == 0:
		live_count += 1
	var size_scale := sqrt(smoke_scale)
	puff.age = 0.0
	puff.gravel_dust = gravel_dust
	puff.life = lerpf(.28, LIFE, density)
	puff.birth_width = lerpf(.10, .78, density) * size_scale
	puff.growth = lerpf(.32, 1.35, density) * size_scale * (1.0 + .16 * cos(i * 5.0))
	puff.width = puff.birth_width
	puff.birth_opacity = minf(1.0, lerpf(.05, 1.10, density) * size_scale)
	puff.opacity = puff.birth_opacity
	puff.normal = normal
	puff.position = point + normal * (.035 + puff.width * .30) + outward * .10
	puff.speed = outward * (2.7 + .5 * sin(i * 4.0)) + normal * 1.3 + drift
	puff.basis = Basis(normal, i * 2.4) * Basis(Quaternion(Vector3.UP, normal))
	_write(i, puff)
	mesh.visible_instance_count = maxi(mesh.visible_instance_count, i + 1)

func advance(dt: float) -> void:
	for i in mesh.visible_instance_count:
		var puff := puffs[i]
		if puff.opacity == 0:
			continue
		puff.age += dt
		if puff.age + .000001 >= puff.life:
			_hide(i, puff)
			live_count -= 1
			continue
		var stage := floorf(STAGES * puff.age / puff.life) / STAGES
		var growth := ease(minf(stage * 1.4, 1.0), .75)
		var width := puff.birth_width + puff.growth * growth
		puff.position += puff.speed * dt + puff.normal * ((width - puff.width) * .30)
		puff.width = width
		puff.opacity = puff.birth_opacity * (1.0 - smoothstep(.48, 1.0, stage))
		_write(i, puff)
	if live_count == 0:
		mesh.visible_instance_count = 0
		next_puff = 0

func clear() -> void:
	for i in mesh.visible_instance_count:
		_hide(i, puffs[i])
	mesh.visible_instance_count = 0
	next_puff = 0
	live_count = 0

func _write(i: int, puff: Puff) -> void:
	mesh.set_instance_transform(i, Transform3D(puff.basis.scaled(Vector3.ONE * puff.width), puff.position))
	# Compatibility packs custom data into normalized bytes.
	mesh.set_instance_custom_data(i, Color(puff.opacity, puff.width / 8.0, float(puff.gravel_dust), 0.0))

func _hide(i: int, puff: Puff) -> void:
	puff.opacity = 0.0
	mesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), puff.position))

func _make_cluster(material: Material) -> ArrayMesh:
	var phi := (1.0 + sqrt(5.0)) * .5
	var vertices := PackedVector3Array([
		Vector3(-1, phi, 0), Vector3(1, phi, 0), Vector3(-1, -phi, 0), Vector3(1, -phi, 0),
		Vector3(0, -1, phi), Vector3(0, 1, phi), Vector3(0, -1, -phi), Vector3(0, 1, -phi),
		Vector3(phi, 0, -1), Vector3(phi, 0, 1), Vector3(-phi, 0, -1), Vector3(-phi, 0, 1),
	])
	for i in vertices.size():
		vertices[i] = vertices[i].normalized()
	var faces := PackedInt32Array([
		0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11,
		1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9,
		4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1,
	])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	# XYZ is the lobe center. W is its radius in units of nominal puff width.
	for lobe in [
		Vector4(-.08, .05, .04, .34), Vector4(.23, -.04, .04, .27),
		Vector4(-.27, -.07, -.10, .24), Vector4(.03, .24, -.14, .25),
	]:
		var center := Vector3(lobe.x, lobe.y, lobe.z)
		for i in range(0, faces.size(), 3):
			var a := vertices[faces[i]]
			var b := vertices[faces[i + 1]]
			var c := vertices[faces[i + 2]]
			var ab := (a + b).normalized()
			var bc := (b + c).normalized()
			var ca := (c + a).normalized()
			# One subdivision, with clockwise front faces in Godot.
			for vertex in [a, ca, ab, b, ab, bc, c, bc, ca, ab, ca, bc]:
				surface.set_normal(vertex)
				surface.add_vertex(center + vertex * lobe.w)
	surface.index()
	return surface.commit()
