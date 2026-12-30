extends Node3D

const ArcadeCar := preload("res://scripts/car.gd")
@export var use_cel_shader: bool = true
@export var show_roadside: bool = true

# California Gold preset (docs/art-bible.md, picked Dec 29 2026)
const GRASS_COLOR: Color = Color(0.922, 0.639, 0.278)  # #EBA347
const ROAD_COLOR: Color = Color(0.314, 0.224, 0.196, 1.0)  # #503932
const SUN_COLOR: Color = Color(1.0, 0.859, 0.569)  # #FFDB91

# California Gold remains the normal launch preset.
var last_light := "--last-light" in OS.get_cmdline_user_args()

func _ready() -> void:
	_build_ground()
	_load_road()
	_spawn_car()
	_add_environment()
	if show_roadside:
		var roadside := preload("res://scripts/roadside.gd").new()
		roadside.name = "Roadside"
		add_child(roadside)
		roadside.build($car, use_cel_shader)
		if last_light:
			roadside.material.set_shader_parameter("last_light", true)
	if "--chassis" in OS.get_cmdline_user_args() and not get_tree().has_meta("return_to_arcade"):
		_start_chassis()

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
	var terrain_shader: ShaderMaterial = ShaderMaterial.new()
	terrain_shader.shader = load("res://assets/terrain.gdshader")
	terrain_shader.set_shader_parameter("cel", use_cel_shader)
	terrain_shader.set_shader_parameter("last_light", last_light)
	terrain_shader.set_shader_parameter("grass_color", Color("604054") if last_light else GRASS_COLOR)
	terrain_shader.set_shader_parameter("rock_color", Color(0.357, 0.290, 0.212))  # #5B4A36

	_apply_material_to_meshes(terrain_instance, terrain_shader)

func _load_road() -> void:
	var road_scene: PackedScene = load("res://assets/m1_road.gltf")
	if road_scene == null:
		push_warning("Could not load res://assets/m1_road.gltf")
		return
	var road_instance: Node3D = road_scene.instantiate()
	road_instance.name = "road"
	add_child(road_instance)

	var road_shader := ShaderMaterial.new()
	road_shader.shader = load("res://assets/road_asphalt.gdshader")
	road_shader.set_shader_parameter("cel", use_cel_shader)
	road_shader.set_shader_parameter("last_light", last_light)
	road_shader.set_shader_parameter("base_color", Color("302748") if last_light else ROAD_COLOR)
	# Apply to all MeshInstance3D nodes under the road instance.
	_apply_material_to_meshes(road_instance, road_shader)

func _apply_material_to_meshes(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		node.material_override = material
		node.lod_bias = 128.0  # Keep the carved triangles at driving distances.
	for child in node.get_children():
		_apply_material_to_meshes(child, material)

func _spawn_car() -> void:
	var car: CharacterBody3D = CharacterBody3D.new()
	car.name = "car"

	var car_script: Script = load("res://scripts/car.gd")
	car.set_script(car_script)

	var car_mesh := preload("res://scripts/coupe.gd").new()
	car_mesh.name = "car_mesh"
	car_mesh.last_light = last_light
	car_mesh.rotation.y = PI  # Model nose +Z, controller forward -Z.
	car.add_child(car_mesh)

	var pivot: Node3D = Node3D.new()
	pivot.name = "camera_pivot"
	car.add_child(pivot)

	var cam: Camera3D = Camera3D.new()
	cam.name = "chase_camera"
	var cam_t: Transform3D = cam.transform
	cam_t.origin = Vector3(0.0, 4.0, -7.0)
	cam.transform = cam_t
	pivot.add_child(cam)

	add_child(car)

func _add_environment() -> void:
	var env: WorldEnvironment = WorldEnvironment.new()
	env.name = "environment"
	add_child(env)

	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY

	var sky := Sky.new()
	if last_light:
		var dusk := ShaderMaterial.new()
		dusk.shader = preload("res://assets/last_light.gdshader")
		sky.sky_material = dusk
	else:
		var palette := ProceduralSkyMaterial.new()
		palette.sky_top_color = Color("659bd8")
		palette.sky_horizon_color = Color("ffdeb9")
		palette.ground_horizon_color = palette.sky_horizon_color
		palette.sky_curve = 0.12
		sky.sky_material = palette
	environment.sky = sky

	# Fade distant ridges into mauve without washing out the painted sky.
	environment.fog_enabled = true
	if last_light:
		environment.fog_sky_affect = 0.0
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color("ae83ac") if last_light else Color(0.95, 0.85, 0.70)
	environment.fog_depth_begin = 45.0 if last_light else 200.0
	environment.fog_depth_end = 720.0 if last_light else 2600.0
	environment.fog_density = 1.0

	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("594afa") if use_cel_shader else Color("ede5ff")
	if last_light:
		environment.ambient_light_color = Color("b695d8")
	environment.ambient_light_energy = 0.25 if last_light else 0.50

	env.environment = environment

	# Directional sun light.
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "sun"
	sun.light_color = Color("ff936e") if last_light else SUN_COLOR
	sun.light_energy = 0.86
	sun.shadow_enabled = true
	# Avoid resubmitting the entire terrain for each shadow cascade.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.rotation_degrees = Vector3(-13, -125, 0) if last_light else Vector3(-28, -45, 0)
	add_child(sun)

# Switch at the current driving position so any stretch can be tested.
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		if $car is RigidBody3D:
			get_tree().set_meta("return_to_arcade", true)
			get_tree().reload_current_scene()
		else:
			_start_chassis()

func _start_chassis() -> void:
	for surface in [$road, $terrain]:
		for part: MeshInstance3D in surface.find_children("*", "MeshInstance3D", true, false):
			part.create_trimesh_collision()
			for body_node in part.find_children("*","StaticBody3D",true,false):
				body_node.set_meta("surface","grass" if surface == $terrain else "asphalt")
	var old := $car as ArcadeCar
	var body := preload("res://scripts/chassis.gd").new()
	body.name = "car"
	body.model.last_light = last_light
	body.set_route(old.centerline, old.road_half_width)
	body.transform = old.transform
	body.position.y += 0.12
	body.linear_velocity = old.velocity
	# The ribbon begins under the axle midpoint on a 38% grade.
	# Use the first long straight when entering from the initial spawn.
	if old.centerline.size() > 7 and old.position.distance_to(old.centerline[0]) < 3.0:
		var a: Vector3 = old.centerline[6]
		var b: Vector3 = old.centerline[7]
		body.position = a.lerp(b, 0.2) + Vector3.UP * 0.62
		body.basis = Basis.looking_at(b - a)
	remove_child(old)
	old.queue_free()
	add_child(body)
	body.add_child(preload("res://scripts/chassis_view.gd").new())
