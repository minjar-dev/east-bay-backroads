extends Node3D

@export var use_cel_shader: bool = true
@export var show_roadside: bool = true

# California Gold preset (docs/art-bible.md, picked Dec 29 2026)
const GRASS_COLOR: Color = Color(0.922, 0.639, 0.278)  # #EBA347
const ROAD_COLOR: Color = Color(0.314, 0.224, 0.196, 1.0)  # #503932
const SUN_COLOR: Color = Color(1.0, 0.859, 0.569)  # #FFDB91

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
	terrain_shader.set_shader_parameter("grass_color", GRASS_COLOR)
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
	road_shader.set_shader_parameter("base_color", ROAD_COLOR)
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

	var car_mesh: MeshInstance3D = MeshInstance3D.new()
	car_mesh.name = "car_mesh"
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(2.0, 1.0, 4.0)
	car_mesh.mesh = box

	var car_mat := ShaderMaterial.new()
	car_mat.shader = load("res://assets/cel_shader.gdshader")
	car_mat.set_shader_parameter("cel", use_cel_shader)
	car_mesh.material_override = car_mat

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
	# WorldEnvironment: procedural sky + fog (California Gold).
	var env: WorldEnvironment = WorldEnvironment.new()
	env.name = "environment"
	add_child(env)

	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY

	var sky := Sky.new()
	var palette := ProceduralSkyMaterial.new()
	palette.sky_top_color = Color("659bd8")
	palette.sky_horizon_color = Color("ffdeb9")
	palette.ground_horizon_color = palette.sky_horizon_color
	palette.sky_curve = 0.12
	sky.sky_material = palette
	environment.sky = sky

	# Warm linear fog matched to ~7 km road length.
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.95, 0.85, 0.70)
	environment.fog_depth_begin = 200.0
	environment.fog_depth_end = 2600.0
	environment.fog_density = 1.0

	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("ede5ff")
	environment.ambient_light_energy = 0.50

	env.environment = environment

	# Directional sun light.
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "sun"
	sun.light_color = SUN_COLOR
	sun.light_energy = 0.86
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-28, -45, 0)
	add_child(sun)
