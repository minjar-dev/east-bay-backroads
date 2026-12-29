extends Node3D

@export var ground_size: float = 2000.0

# California Gold preset (docs/art-bible.md, picked Dec 29 2026)
const GRASS_COLOR: Color = Color(0.922, 0.639, 0.278)  # #EBA347
const ROAD_COLOR: Color = Color(0.314, 0.224, 0.196, 1.0)  # #503932
const SUN_COLOR: Color = Color(1.0, 0.859, 0.569)  # #FFDB91

func _ready() -> void:
	_build_ground()
	_load_road()
	_spawn_car()
	_add_environment()

func _build_ground() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "ground"
	add_child(ground)

	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.name = "collision"
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(ground_size, 1.0, ground_size)
	collision.shape = shape
	ground.add_child(collision)

	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = "mesh"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(ground_size, ground_size)
	mesh.mesh = plane

	# Dry-grass material (#EBA347).
	var grass_mat: StandardMaterial3D = StandardMaterial3D.new()
	grass_mat.albedo = GRASS_COLOR
	mesh.material_override = grass_mat

	ground.add_child(mesh)

func _load_road() -> void:
	var road_scene: PackedScene = load("res://assets/m1_road.gltf")
	if road_scene == null:
		push_warning("Could not load res://assets/m1_road.gltf")
		return
	var road_instance: Node3D = road_scene.instantiate()
	road_instance.name = "road"
	add_child(road_instance)

	# Asphalt shader with procedural edge lines + center dashes from UVs.
	var road_shader: ShaderMaterial = ShaderMaterial.new()
	road_shader.shader = load("res://assets/road_asphalt.gdshader")
	road_shader.set_parameter("base_color", ROAD_COLOR)

	# Apply to all MeshInstance3D nodes under the road instance.
	_apply_material_to_meshes(road_instance, road_shader)

func _apply_material_to_meshes(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		node.material_override = material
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

	# Visible car color (contrasting, not default gray).
	var car_mat: StandardMaterial3D = StandardMaterial3D.new()
	car_mat.albedo = Color(0.878, 0.251, 0.125)  # #E04020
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
	environment.background_mode = Environment.BG_MODE_SKY

	var sky: ProceduralSky = ProceduralSky.new()
	sky.sun_color = SUN_COLOR
	sky.sky_alteration = 0.6
	environment.sky = sky

	# Warm linear fog matched to ~7 km road length.
	environment.fog_mode = Environment.FOG_LINEAR
	environment.fog_color = Color(0.95, 0.85, 0.70)
	environment.fog_begin = 200.0
	environment.fog_end = 6000.0
	environment.fog_amount = 1.0

	environment.ambient_light_color = Color(0.4, 0.35, 0.30)
	environment.ambient_light_energy = 0.6

	env.environment = environment

	# Directional sun light.
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "sun"
	sun.color = SUN_COLOR
	sun.energy = 1.2
	sun.enabled = true
	sun.shadow_enabled = true
	sun.transform = Transform3D(Basis(Vector3(1, 0, 0), deg_to_rad(30)), Vector3(0, 0, 0))
		.rotated(Vector3(0, 1, 0), deg_to_rad(-45))
	add_child(sun)
