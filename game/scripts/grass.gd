extends Node3D

# Grass tufts instanced along the road corridor (style/ambience).
# One MultiMesh draw, golden California Gold palette, vertex wind sway and an
# alpha distance fade that begins at fade_start metres from the camera.

@export var seed: int = 137
@export var instance_count: int = 600
@export var edge_near: float = 0.7      # metres beyond the road edge where tufts start
@export var edge_far: float = 22.0      # metres beyond the road edge where tufts end
@export var fade_start: float = 150.0   # metres from camera where alpha fade begins
@export var fade_end: float = 230.0     # metres from camera where alpha fade completes
@export var sway_speed: float = 1.6
@export var sway_amount: float = 0.18
@export var last_light: bool = false

const BLADE_LEN: float = 0.55
const BLADES_PER_TUFT: int = 12

var multimesh: MultiMesh
var batch: MultiMeshInstance3D
var material: ShaderMaterial
var camera: Node3D
var built: bool = false

func _ready() -> void:
	# Defer so ../car (spawned by main.gd) exists before we read its centerline.
	call_deferred("_build")

func set_last_light(value: bool) -> void:
	last_light = value
	if material != null:
		material.set_shader_parameter("last_light", last_light)
		material.set_shader_parameter("grass_color", _grass_color())

func _build() -> void:
	if built:
		return
	var car := get_node_or_null("../car")
	if car == null:
		push_warning("grass.gd: no ../car; deferring build")
		call_deferred("_build")
		return
	var centerline: Array[Vector3] = car.centerline
	var half_width: float = float(car.road_half_width)
	camera = get_node_or_null("../car/camera_pivot/chase_camera")
	if centerline.size() < 2:
		push_warning("grass.gd: centreline empty")
		return

	var tuft: Mesh = _make_tuft_mesh()

	material = ShaderMaterial.new()
	material.shader = preload("res://assets/grass.gdshader")
	material.set_shader_parameter("cel", true)
	material.set_shader_parameter("last_light", last_light)
	material.set_shader_parameter("grass_color", _grass_color())
	material.set_shader_parameter("blade_len", BLADE_LEN)
	material.set_shader_parameter("fade_start", fade_start)
	material.set_shader_parameter("fade_end", fade_end)
	material.set_shader_parameter("sway_speed", sway_speed)
	material.set_shader_parameter("sway_amount", sway_amount)

	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = tuft
	multimesh.instance_count = instance_count

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed

	for i in range(instance_count):
		var seg: int = rng.randi_range(1, centerline.size() - 1)
		var t: float = rng.randf()
		var base: Vector3 = centerline[seg - 1].lerp(centerline[seg], t)
		var tangent: Vector3 = (centerline[seg] - centerline[seg - 1]).normalized()
		var side: Vector3 = tangent.cross(Vector3.UP).normalized()
		if rng.randf() < 0.5:
			side = -side
		var lateral: float = half_width + rng.randf_range(edge_near, edge_far)
		var p: Vector3 = base + side * lateral
		var height: float = _sample_terrain_height(car, p.x, p.z)
		var transform: Transform3D = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, height, p.z))
		multimesh.set_instance_transform(i, transform)

	batch = MultiMeshInstance3D.new()
	batch.name = "Grass"
	batch.multimesh = multimesh
	batch.material_override = material
	batch.visibility_range_end = 2600.0  # Match Gold fog end; shader alpha-fades first.
	add_child(batch)
	built = true
	set_process(true)
	print("Grass: ", instance_count, " tufts along corridor")

func _process(_delta: float) -> void:
	if material != null and camera != null:
		material.set_shader_parameter("camera_position", camera.global_position)

func _sample_terrain_height(car: Node, x: float, z: float) -> float:
	if car.has_method("sample_terrain_height"):
		return float(car.sample_terrain_height(x, z))
	return 0.0

func _grass_color() -> Color:
	return Color("604054") if last_light else Color("eba347")  # Gold / Last Light grass

func _make_tuft_mesh() -> Mesh:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	var root_color: Color = Color("503932")
	var trng: RandomNumberGenerator = RandomNumberGenerator.new()
	trng.seed = 99
	var normal_up_bias: float = 0.8

	var vi: int = 0
	for i in range(BLADES_PER_TUFT):
		var angle: float = float(i) * TAU / BLADES_PER_TUFT
		var dir: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var width_vec: Vector3 = Vector3(-dir.z, 0.0, dir.x) * 0.045
		var lean: Vector3 = dir * 0.10
		var root: Vector3 = Vector3(0, -0.02, 0)
		var tip: Vector3 = Vector3.UP * BLADE_LEN + lean
		var tip_color: Color = Color("eba347").lerp(Color("ffdb91"), trng.randf())
		var normal: Vector3 = (dir * 0.6 + Vector3.UP * normal_up_bias).normalized()

		surface.set_color(root_color)
		surface.set_normal(normal)
		surface.add_vertex(root - width_vec)
		surface.set_color(root_color)
		surface.set_normal(normal)
		surface.add_vertex(root + width_vec)
		surface.set_color(tip_color)
		surface.set_normal(normal)
		surface.add_vertex(tip - width_vec)
		surface.set_color(tip_color)
		surface.set_normal(normal)
		surface.add_vertex(tip + width_vec)

		surface.add_index(vi + 0)
		surface.add_index(vi + 1)
		surface.add_index(vi + 2)
		surface.add_index(vi + 1)
		surface.add_index(vi + 3)
		surface.add_index(vi + 2)
		vi += 4

	surface.index()
	return surface.commit()
