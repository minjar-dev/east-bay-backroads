extends Node3D

# Presentation only. World-space geometry stays put as the chase view moves.
const Chassis := preload("res://scripts/chassis.gd")
const PUFFS := 24
const MARKS := 160
const LIFE := .29

class SpeedLines extends Node2D:
	var phase := 0.0

	func _draw() -> void:
		var size := get_viewport_rect().size
		var focus := size * Vector2(.5, .40)
		for i in 32:
			var side := 0.0 if i % 2 == 0 else 1.0
			var edge := Vector2(side, fposmod(i * .618, 1.0)) * size
			var t := fposmod(phase + i * .347, 1.0)
			var tip := edge.lerp(focus, (.22 + .16 * sin(i * 17.0)) * (1.0 - t))
			var width := Vector2.DOWN * size.y * (.0015 + .003 * t)
			var ink := Color("ffebc1") if i % 3 else Color("382146")
			ink.a = .7 * sin(PI * t)
			draw_colored_polygon(PackedVector2Array([edge - width, tip, edge + width]), ink)

var camera: Camera3D
var base_fov: float
var lines := SpeedLines.new()
var enabled := "--no-drift-fx" not in OS.get_cmdline_user_args()
var intensity := 0.0
var previous := [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
var cooldown := [0.0, 0.0, 0.0, 0.0]
var puffs: Array[Sprite3D] = []
var puff_count := 0
var next_puff := 0
var ages := PackedFloat32Array()
var puff_density := PackedFloat32Array()
var speeds := PackedVector3Array()
var marks := MultiMesh.new()
var mark_count := 0
var next_mark := 0
var expires := PackedFloat64Array()
var mark_alpha := PackedFloat32Array()
var elapsed := 0.0

func setup(cam: Camera3D) -> void:
	camera = cam
	base_fov = cam.fov
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	layer.add_child(lines)
	lines.hide()

func _build_trails() -> void:
	ages.resize(PUFFS)
	ages.fill(LIFE + 1)
	speeds.resize(PUFFS)
	puff_density.resize(PUFFS)
	for i in PUFFS:
		var puff := Sprite3D.new()
		puff.texture = preload("res://assets/materials/drift-puff.svg")
		puff.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.hide()
		add_child(puff)
		puffs.append(puff)

	var brush := StandardMaterial3D.new()
	brush.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brush.albedo_texture = preload("res://assets/materials/drift-tread.svg")
	brush.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	brush.render_priority = -2
	brush.vertex_color_use_as_albedo = true
	brush.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	quad.material = brush
	marks.mesh = quad
	marks.transform_format = MultiMesh.TRANSFORM_3D
	marks.use_colors = true
	marks.instance_count = MARKS
	marks.visible_instance_count = 0
	expires.resize(MARKS)
	mark_alpha.resize(MARKS)
	var trails := MultiMeshInstance3D.new()
	trails.multimesh = marks
	trails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trails)

func step(dt: float, forward: float, wheels: Array[Chassis.Wheel] = []) -> void:
	if not enabled:
		return
	var target := smoothstep(18.0, 25.0, forward)
	intensity = lerpf(intensity, target, 1.0 - exp(-7 * dt))
	if intensity < .001:
		intensity = 0
	camera.fov = base_fov + 6 * intensity
	lines.visible = intensity > 0
	if lines.visible:
		lines.phase = fposmod(lines.phase + dt * 2.8, 1.0)
		lines.modulate.a = intensity
		lines.queue_redraw()
	if wheels.is_empty():
		return
	if puffs.is_empty():
		_build_trails()
	elapsed += dt
	if puff_count or mark_count:
		_age_trails(dt)
	for i in wheels.size():
		var w := wheels[i]
		var lateral := 0.0
		if i >= 2 and forward >= 6 and w.on_pavement():
			lateral = smoothstep(10.0, 30.0, absf(w.tire.angle_deg))
		var longitudinal := smoothstep(.20, .75, w.powered_slip())
		var density := maxf(lateral, longitudinal)
		if density <= 0:
			previous[i] = Vector3.INF
			cooldown[i] = 0.0
			continue
		var point := w.point + .018 * w.normal
		var last: Vector3 = previous[i]
		if not last.is_finite() or point.distance_to(last) > 1.5:
			previous[i] = point
		elif point.distance_to(last) >= .32:
			_mark(last, point, w.normal, density)
			previous[i] = point
		cooldown[i] -= dt
		if cooldown[i] <= 0:
			var outward := camera.global_basis.x * (-1 if i % 2 == 0 else 1)
			_emit(point, outward, w.normal, forward, density)
			cooldown[i] = lerpf(.075, .024, density)

func _emit(point: Vector3, outward: Vector3, normal: Vector3, forward: float, density := 1.0) -> void:
	var i := next_puff
	next_puff = (i + 1) % PUFFS
	var puff := puffs[i]
	if not puff.visible:
		puff_count += 1
	ages[i] = 0
	puff_density[i] = density
	# Carry a little momentum so billows overlap at highway speed.
	speeds[i] = outward * (2.7 + .5 * sin(i * 4.0)) + normal * 1.3 \
			- camera.global_basis.z.slide(normal).normalized() * forward * .46
	puff.position = point + normal * .07 + outward * .15
	puff.flip_h = i % 3 == 0
	puff.pixel_size = lerpf(.22, .38, density) / puff.texture.get_width()
	puff.modulate.a = lerpf(.28, 1.0, density)
	puff.show()

func _mark(a: Vector3, b: Vector3, normal: Vector3, density := 1.0) -> void:
	var along := b - a
	var across := along.cross(normal).normalized() * .26
	var axes := Basis(across, along + along.normalized() * .025, normal)
	marks.set_instance_transform(next_mark, Transform3D(axes, (a + b) * .5))
	marks.set_instance_color(next_mark, Color(1, 1, 1, lerpf(.25, .88, density)))
	expires[next_mark] = elapsed + 2.8
	next_mark = (next_mark + 1) % MARKS
	mark_count = mini(mark_count + 1, MARKS)
	marks.visible_instance_count = maxi(marks.visible_instance_count, mark_count)

func _age_trails(dt: float) -> void:
	for i in PUFFS:
		var puff := puffs[i]
		if not puff.visible:
			continue
		ages[i] += dt
		if ages[i] >= LIFE:
			puff.hide()
			puff_count -= 1
			continue
		puff.position += speeds[i] * dt
		var width := .38 + (1.35 + .28 * cos(i * 5.0)) * ease(ages[i] / LIFE, .45)
		puff.pixel_size = width * lerpf(.65, 1.0, puff_density[i]) / puff.texture.get_width()
		puff.modulate.a = lerpf(.28, 1.0, puff_density[i]) * (1.0 - smoothstep(.17, LIFE, ages[i]))
	if mark_count:
		for i in marks.visible_instance_count:
			var left := expires[i] - elapsed
			if expires[i] == 0 or left > .6:
				continue
			marks.set_instance_color(i, Color(1, 1, 1, mark_alpha[i] * smoothstep(0, .6, left)))
			if left <= 0:
				mark_count -= 1
				expires[i] = 0
		if not mark_count:
			marks.visible_instance_count = 0
			next_mark = 0

func clear() -> void:
	camera.fov = base_fov
	intensity = 0
	lines.hide()
	for puff in puffs:
		puff.hide()
	puff_count = 0
	mark_count = 0
	next_mark = 0
	if marks.instance_count:
		marks.visible_instance_count = 0
	expires.fill(0)
	previous.fill(Vector3.INF)
	cooldown.fill(0.0)
