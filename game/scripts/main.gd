extends Node3D

const ArcadeCar := preload("res://scripts/car.gd")
const GravelShoulder := preload("res://scripts/gravel_shoulder.gd")
const DriveCamera := preload("res://scripts/drive_camera.gd")
const Chassis := preload("res://scripts/chassis.gd")
const ChassisView := preload("res://scripts/chassis_view.gd")
const Catalog := preload("res://scripts/car_catalog.gd")
const CarSelect := preload("res://scripts/car_select.gd")
@export var use_cel_shader: bool = true
@export var show_roadside: bool = true

# California Gold preset (docs/art-bible.md, picked Dec 29 2026)
const GRASS_COLOR: Color = Color(0.922, 0.639, 0.278)  # #EBA347
const ROAD_COLOR: Color = Color(0.314, 0.224, 0.196, 1.0)  # #503932
const SUN_COLOR: Color = Color(1.0, 0.859, 0.569)  # #FFDB91

var start_arcade := "--arcade" in OS.get_cmdline_user_args() and "--chassis" not in OS.get_cmdline_user_args()
var collision_ready := false
var terrain_shader := ShaderMaterial.new()
var road_shader := ShaderMaterial.new()
var shoulder: GravelShoulder
var gold_sky := ProceduralSkyMaterial.new()
var dusk_sky := ShaderMaterial.new()
var status := Label.new()
var car_select := CarSelect.new()
# Standalone capture and regression scripts instantiate the driving scene directly.
var launch_selector := "--script" not in OS.get_cmdline_args() and "-s" not in OS.get_cmdline_args()
var active_car_id := Catalog.DEFAULT
var last_light := "--last-light" in OS.get_cmdline_user_args()

func _ready() -> void:
	_build_ground()
	var asphalt := _load_road()
	_spawn_car()
	if asphalt != null:
		shoulder = GravelShoulder.new()
		shoulder.name = "GravelShoulder"
		add_child(shoulder)
		shoulder.build(asphalt, $car, use_cel_shader)
	$Grass.build($car)
	_add_environment()
	if show_roadside:
		var roadside := preload("res://scripts/roadside.gd").new()
		roadside.name = "Roadside"
		add_child(roadside)
		roadside.build($car, use_cel_shader)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	status.position = Vector2(20, 15)
	status.add_theme_font_size_override("font_size", 19)
	status.add_theme_constant_override("outline_size", 6)
	overlay.add_child(status)
	_apply_palette()
	if start_arcade:
		_update_status()
	else:
		_start_chassis()

	add_child(car_select)
	car_select.confirmed.connect(_select_car)
	if launch_selector and "--skip-car-select" not in OS.get_cmdline_user_args():
		car_select.open(active_car_id, last_light, true)

func _build_ground() -> void:
	# Terrain mesh built from SRTM DEM (tools/build_terrain.py). Replaces the
	# flat ground plane so the road sits on real hills.
	var terrain_scene: PackedScene = load("res://assets/m1_terrain.gltf")
	if terrain_scene == null:
		push_warning("Could not load res://assets/m1_terrain.gltf; " +
					 "run tools/build_terrain.py first")
		return
	var terrain_instance: Node3D = terrain_scene.instantiate()
	terrain_instance.name = "terrain"
	add_child(terrain_instance)

	# Terrain material: dry grass with slope-based rock tint.
	terrain_shader.shader = load("res://assets/terrain.gdshader")
	terrain_shader.set_shader_parameter("cel", use_cel_shader)
	terrain_shader.set_shader_parameter("rock_color", Color(0.357, 0.290, 0.212))  # #5B4A36

	_apply_material_to_meshes(terrain_instance, terrain_shader)

func _load_road() -> MeshInstance3D:
	var road_scene: PackedScene = load("res://assets/m1_road.gltf")
	if road_scene == null:
		push_warning("Could not load res://assets/m1_road.gltf")
		return
	var road_instance: Node3D = road_scene.instantiate()
	road_instance.name = "road"
	add_child(road_instance)

	road_shader.shader = load("res://assets/road_asphalt.gdshader")
	road_shader.set_shader_parameter("cel", use_cel_shader)
	# Apply to all MeshInstance3D nodes under the road instance.
	_apply_material_to_meshes(road_instance, road_shader)
	return road_instance.find_children("*", "MeshInstance3D").front() as MeshInstance3D

func _apply_material_to_meshes(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		node.material_override = material
		node.lod_bias = 128.0  # Keep the carved triangles at driving distances.
	for child in node.get_children():
		_apply_material_to_meshes(child, material)

func _spawn_car() -> void:
	var car := ArcadeCar.new()
	car.name = "car"

	var car_mesh := preload("res://scripts/coupe.gd").new()
	car_mesh.last_light = last_light
	car_mesh.name = "car_mesh"
	car_mesh.rotation.y = PI  # Model nose +Z, controller forward -Z.
	car.add_child(car_mesh)

	add_child(car)
	car.chase_camera.view_changed.connect(_update_status)

func _add_environment() -> void:
	# WorldEnvironment: procedural sky + fog (California Gold).
	var env: WorldEnvironment = WorldEnvironment.new()
	env.name = "environment"
	add_child(env)

	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY

	var sky := Sky.new()
	gold_sky.sky_top_color = Color("659bd8")
	gold_sky.sky_horizon_color = Color("ffdeb9")
	gold_sky.ground_horizon_color = gold_sky.sky_horizon_color
	gold_sky.sky_curve = 0.12
	dusk_sky.shader = preload("res://assets/last_light.gdshader")
	environment.sky = sky

	# Warm linear fog matched to ~7 km road length.
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_density = 1.0

	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR

	env.environment = environment

	# Directional sun light.
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "sun"
	sun.light_energy = 0.86
	sun.shadow_enabled = true
	# Avoid resubmitting the entire terrain for each shadow cascade.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)

func _apply_palette() -> void:
	var env: Environment = $environment.environment
	env.sky.sky_material = dusk_sky if last_light else gold_sky
	env.fog_sky_affect = 0.0 if last_light else 1.0
	env.fog_depth_begin = 45.0 if last_light else 200.0
	env.fog_depth_end = 720.0 if last_light else 2600.0
	var gold_fill := Color("594afa") if use_cel_shader else Color("ede5ff")
	env.ambient_light_color = Color("b695d8") if last_light else gold_fill
	env.ambient_light_energy = 0.25 if last_light else 0.50
	$sun.rotation_degrees = Vector3(-13, -125, 0) if last_light else Vector3(-28, -45, 0)
	terrain_shader.set_shader_parameter("last_light", last_light)
	road_shader.set_shader_parameter("last_light", last_light)
	if shoulder != null and shoulder.material_override != null:
		shoulder.material_override.set_shader_parameter("last_light", last_light)
	var coupe = $car/car_mesh if $car is ArcadeCar else $car.model
	coupe.last_light = last_light
	env.fog_light_color = Color("ae83ac") if last_light else Color(0.95, 0.85, 0.70)
	$sun.light_color = Color("ff936e") if last_light else SUN_COLOR
	terrain_shader.set_shader_parameter("grass_color", Color("604054") if last_light else GRASS_COLOR)
	road_shader.set_shader_parameter("base_color", Color("302748") if last_light else ROAD_COLOR)
	if has_node("Roadside"):
		$Roadside.set_last_light(last_light)
	$Grass.set_last_light(last_light)

func _update_status() -> void:
	var arcade := $car is ArcadeCar
	status.text = "%s · %s    F3 · %s    F4 · %s" % [
		"ARCADE" if arcade else "CHASSIS", "LAST LIGHT" if last_light else "GOLD",
		"chassis" if arcade else "arcade", "Gold" if last_light else "Last Light"]
	if not arcade:
		status.text += "    R · reset    T · spin    F6 · next car"
	status.text += "    Esc / Start · cars"
	var camera := get_viewport().get_camera_3d() as DriveCamera
	if camera != null:
		status.text += "    C / R3 · %s" % camera.view_name()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START and event.pressed:
		car_select.open(active_car_id, last_light, false)
		get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_ESCAPE:
			car_select.open(active_car_id, last_light, false)
		KEY_F6:
			var next := (Catalog.ORDER.find(active_car_id) + 1) % Catalog.ORDER.size()
			_select_car(Catalog.ORDER[next])
		KEY_F3:
			if $car is ArcadeCar:
				_start_chassis()
			else:
				# Restart arcade at the origin without reloading scenery or losing F4.
				var body := $car
				remove_child(body)
				body.queue_free()
				_spawn_car()
				_update_status()
		KEY_F4:
			last_light = not last_light
			_apply_palette()
			_update_status()

func _build_collision() -> void:
	var start := Time.get_ticks_usec()
	_mesh_collision($road, "asphalt")
	var car := $car as ArcadeCar
	if car.heights.is_empty():
		_mesh_collision($terrain, "grass")
	else:
		_terrain_collision(car)
		if shoulder != null and shoulder.contact_shape != null:
			var apron_contact := StaticBody3D.new()
			apron_contact.name = "ShoulderContact"
			apron_contact.set_meta("surface", "grass")
			var collider := CollisionShape3D.new()
			collider.shape = shoulder.contact_shape
			apron_contact.add_child(collider)
			$terrain.add_child(apron_contact)
			apron_contact.global_transform = shoulder.global_transform
	collision_ready = true
	print("Road and terrain collision %.1f ms" % ((Time.get_ticks_usec() - start) / 1000.0))

func _mesh_collision(surface: Node3D, material: String) -> void:
	for part: MeshInstance3D in surface.find_children("*", "MeshInstance3D", true, false):
		part.create_trimesh_collision()
		for body in part.find_children("*", "StaticBody3D", true, false):
			body.set_meta("surface", material)

func _terrain_collision(car: ArcadeCar) -> void:
	# Use the carved grid directly instead of indexing 703,752 terrain triangles.
	# Transpose and rotate 90° so rows run toward -Z and the collision
	# triangles share the rendered grid's NE–SW diagonal.
	var cols := car.grid_size.x
	var rows := car.grid_size.y
	var heights := PackedFloat32Array()
	heights.resize(cols * rows)
	for row in rows:
		for col in cols:
			heights[col * rows + row] = car.heights[row * cols + col]
	var grid := HeightMapShape3D.new()
	grid.map_width = rows
	grid.map_depth = cols
	grid.map_data = heights
	var collider := CollisionShape3D.new()
	collider.shape = grid
	var ground := StaticBody3D.new()
	ground.set_meta("surface", "grass")
	var size := Vector2(cols - 1, rows - 1) * car.spacing
	ground.position = Vector3(car.northwest.x + size.x * 0.5, 0, car.northwest.y - size.y * 0.5)
	ground.rotation.y = PI / 2
	ground.scale = Vector3(car.spacing.y, 1, car.spacing.x)
	ground.add_child(collider)
	$terrain.add_child(ground)

func _start_chassis() -> void:
	if not collision_ready:
		_build_collision()
	var old := $car as ArcadeCar
	var body := _new_chassis()
	body.set_route(old.centerline, old.road_half_width)
	body.transform = old.transform
	body.position.y += .12 + float(Catalog.playable(active_car_id).com_height) - .50
	body.linear_velocity = old.velocity
	# The ribbon begins under the axle midpoint on a 38% grade.
	# Use the first long straight when entering from the initial spawn.
	if old.centerline.size() > 7 and old.position.distance_to(old.centerline[0]) < 3.0:
		var a: Vector3 = old.centerline[6]
		var b: Vector3 = old.centerline[7]
		body.position = a.lerp(b, 0.2) + Vector3.UP * (
				.12 + float(Catalog.playable(active_car_id).com_height))
		body.basis = Basis.looking_at(b - a)
	_replace_car(old, body)

func _new_chassis() -> Chassis:
	var body := Chassis.new()
	body.car_id = active_car_id
	body.name = "car"
	body.model = Chassis.model_for(active_car_id)
	body.model.last_light = last_light
	return body

func _select_car(id: String) -> void:
	if id == active_car_id:
		return
	active_car_id = id
	var old := $car as Node3D
	if old is ArcadeCar:
		_start_chassis()
		return
	var body := _new_chassis()
	body.half_width = old.half_width
	body.segments = old.segments
	body.transform = old.get_node("DriveView").start
	body.position.y += float(Catalog.playable(id).com_height) - float(old.com_height)
	_replace_car(old, body)

func _replace_car(old: Node3D, body: Chassis) -> void:
	remove_child(old)
	old.queue_free()
	add_child(body)
	var view := ChassisView.new()
	view.name = "DriveView"
	body.add_child(view)
	view.camera.view_changed.connect(_update_status)
	_update_status()
