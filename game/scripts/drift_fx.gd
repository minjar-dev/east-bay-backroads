extends Node3D

# Presentation only. World-space geometry stays put as the chase view moves.
const Chassis := preload("res://scripts/chassis.gd")
const SmokeProfiles := preload("res://scripts/smoke_profiles.gd")
const PUFFS := 64
const MARKS := 160
const LIFE := .55
const ContactFX := preload("res://scripts/contact_fx.gd")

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
var dust_cooldown := [0.0, 0.0, 0.0, 0.0]
var puffs: Array[Sprite3D] = []
var smoke_scale := SmokeProfiles.scale_for(SmokeProfiles.DEFAULT)
var puff_count := 0
var emissions := Vector4i.ZERO
var next_puff := 0
var ages := PackedFloat32Array()
var puff_density := PackedFloat32Array()
var speeds := PackedVector3Array()
var puff_normals := PackedVector3Array()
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

func configure_smoke(archetype: String, mass_kg := 0.0, rated_kw := 0.0) -> void:
	smoke_scale = SmokeProfiles.scale_for(archetype, mass_kg, rated_kw)

func _build_trails() -> void:
	ages.resize(PUFFS)
	ages.fill(LIFE + 1)
	speeds.resize(PUFFS)
	puff_normals.resize(PUFFS)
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

func step(dt: float, forward: float, wheels: Array[Chassis.Wheel] = [], front_share := .40) -> void:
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
		if forward >= 6 and w.on_pavement():
			var driven := front_share > 0 if i < 2 else front_share < 1
			var angle := absf(w.tire.angle_deg)
			var threshold := 16.0 if i < 2 else 10.0
			lateral = smoothstep(threshold, 30.0, angle) * smoothstep(800.0, 7500.0, ContactFX.lateral_work(w))
			lateral *= 1.0 if driven else 0.10
		var spin := w.powered_slip()
		var longitudinal := smoothstep(.20, .75, spin) * smoothstep(600.0, 12500.0, ContactFX.powered_work(w, spin))
		var mark_density := maxf(lateral, longitudinal)
		var point := w.point + .018 * w.normal
		if mark_density <= 0:
			previous[i] = Vector3.INF
		else:
			var last: Vector3 = previous[i]
			if not last.is_finite() or point.distance_to(last) > 1.5:
				previous[i] = point
			elif point.distance_to(last) >= .32:
				_mark(last, point, w.normal, mark_density)
				previous[i] = point

		var tread_mps := w.tire.omega * Chassis.Tire.R
		var slip_power := absf(w.tire.force.x * (tread_mps - w.velocity.x))
		var powered_smoke := smoothstep(.20, .75, spin) * smoothstep(600.0, 12500.0, slip_power)
		var tread_factor := lerpf(.65, 1.0, smoothstep(0.0, 24.0, absf(tread_mps)))
		var smoke_density := maxf(lateral, powered_smoke) * tread_factor
		if smoke_density > 0:
			cooldown[i] -= dt
			if cooldown[i] <= 0:
				var outward := camera.global_basis.x * (-1 if i % 2 == 0 else 1)
				_emit(point, outward, w.normal, forward, smoke_density)
				emissions[i] += 1
				var rate := minf(60.0, lerpf(3.3, 50.0, smoke_density) * smoke_scale)
				cooldown[i] += 1.0 / rate
		else:
			cooldown[i] = 0.0
		# Gravel dust: light puffs, no tread marks, separate from asphalt smoke.
		if w.tire.surface == "gravel" and w.contact and w.load_n > 0 and forward >= 5.0:
			var angle := absf(w.tire.angle_deg)
			var dust := smoothstep(4.0, 20.0, angle) * smoothstep(400.0, 4000.0, ContactFX.lateral_work(w))
			if dust > 0:
				dust_cooldown[i] -= dt
				if dust_cooldown[i] <= 0:
					var outward := camera.global_basis.x * (-1 if i % 2 == 0 else 1)
					_emit(point, outward, w.normal, forward, dust * 0.5)
					emissions[i] += 1
					dust_cooldown[i] = lerpf(0.45, 0.10, dust)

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
	puff_normals[i] = normal
	var width := _puff_width(density)
	puff.position = point + normal * (.07 + width * .28) + outward * .15
	puff.flip_h = i % 3 == 0
	puff.pixel_size = width / puff.texture.get_width()
	puff.modulate.a = _puff_opacity(density)
	puff.show()

func _puff_width(density: float) -> float:
	return lerpf(.10, .78, density) * sqrt(smoke_scale)

func _puff_opacity(density: float) -> float:
	return minf(.96, lerpf(.05, .96, density) * sqrt(smoke_scale))

func _mark(a: Vector3, b: Vector3, normal: Vector3, density := 1.0) -> void:
	var along := b - a
	var across := along.cross(normal).normalized() * .26
	var axes := Basis(across, along + along.normalized() * .025, normal)
	marks.set_instance_transform(next_mark, Transform3D(axes, (a + b) * .5))
	mark_alpha[next_mark] = lerpf(.015, .88, density)
	marks.set_instance_color(next_mark, Color(1, 1, 1, mark_alpha[next_mark]))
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
		var life := lerpf(.28, LIFE, puff_density[i])
		if ages[i] >= life:
			puff.hide()
			puff_count -= 1
			continue
		var age := ages[i] / life
		var density := puff_density[i]
		var width := _puff_width(density) + lerpf(.32, 3.4, density) * sqrt(smoke_scale) \
				* (1.0 + .16 * cos(i * 5.0)) * ease(age, .55)
		var growth := width - puff.pixel_size * puff.texture.get_width()
		puff.position += speeds[i] * dt + puff_normals[i] * (growth * .28)
		puff.pixel_size = width / puff.texture.get_width()
		puff.modulate.a = _puff_opacity(density) * (1.0 - smoothstep(.38, 1.0, age))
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
	emissions = Vector4i.ZERO
	mark_count = 0
	next_mark = 0
	if marks.instance_count:
		marks.visible_instance_count = 0
	expires.fill(0)
	previous.fill(Vector3.INF)
	cooldown.fill(0.0)
