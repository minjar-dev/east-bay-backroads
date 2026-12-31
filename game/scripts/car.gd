extends CharacterBody3D

# Arcade driving constants (meters, seconds)
@export var accel_rate: float = 40.0      # m/s^2
@export var brake_rate: float = 60.0
@export var friction: float = 8.0
@export var max_speed: float = 25.0       # m/s (~90 km/h)
@export var steer_speed: float = 2.0      # rad/s at max speed
@export var road_height_offset: float = 0.5  # controller origin above the ground
@export var camera_distance: float = 7.0
@export var camera_height: float = 4.0

const EARTH_RADIUS_M: float = 6_371_000.0

const Coupe := preload("res://scripts/coupe.gd")
# Ground and roadside tests also instantiate the controller without a visual.
@onready var coupe := get_node_or_null("car_mesh") as Coupe

# Driving state
var speed: float = 0.0
var yaw: float = 0.0  # radians, 0 = facing -Z, positive = left

# Road centerline in local meters: Vector3(x_east, y_elevation, z_north)
var centerline: Array[Vector3] = []

var road_half_width: float
var heights := PackedFloat32Array()
var grid_size: Vector2i
var northwest: Vector2
var spacing: Vector2

func set_terrain(meta: Dictionary) -> void:
	grid_size = Vector2i(int(meta.cols), int(meta.rows))
	northwest = Vector2(meta.x_min, meta.z_max)
	spacing = Vector2(meta.dx, meta.dz)
	heights = PackedFloat32Array(meta.heights)

var controls := preload("res://scripts/controls.gd").new()
var steering := preload("res://scripts/steering.gd").new()
@onready var panel := Label.new()
const DriftFX := preload("res://scripts/drift_fx.gd")
var effects: DriftFX
const DriveCamera := preload("res://scripts/drive_camera.gd")
var chase_camera: DriveCamera

func _ready() -> void:
	var overlay := CanvasLayer.new()
	add_child(overlay)
	panel.position = Vector2(20, 47)
	panel.add_theme_constant_override("outline_size",6)
	overlay.add_child(panel)
	var terrain: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/m1_terrain.meta.json"))
	if terrain is Dictionary and terrain.has("heights"):
		set_terrain(terrain)
	else:
		push_warning("Rebuild terrain with build_terrain.py for off-road height following.")
	_load_route()

	var pivot := Node3D.new()
	pivot.name = "camera_pivot"
	chase_camera = DriveCamera.new()
	chase_camera.name = "chase_camera"
	# Camera3D starts interpolating when it enters the tree.
	chase_camera.transform = global_transform.affine_inverse() * _chase_pose()
	pivot.add_child(chase_camera)
	add_child(pivot)
	if coupe:
		var terrain_height := func(x: float, z: float): return sample_terrain_height(x, z, true)
		chase_camera.bind(coupe, RID(), terrain_height if not heights.is_empty() else Callable())
		effects = DriftFX.new()
		add_child(effects)
		effects.setup(chase_camera)
	_update_visuals()
	reset_physics_interpolation()

func _load_route() -> void:
	# Load road origin from metadata JSON
	var meta_file: FileAccess = FileAccess.open("res://assets/m1_road.meta.json", FileAccess.READ)
	var meta_json: String = meta_file.get_as_text()
	meta_file.close()
	var parsed: Variant = JSON.parse_string(meta_json)
	if not (parsed is Dictionary):
		push_warning("Could not parse m1_road.meta.json")
		return
	var meta: Dictionary = parsed
	road_half_width = float(meta.width_m) * 0.5
	var origin_lat: float = float(meta["origin_lat"])
	var origin_lon: float = float(meta["origin_lon"])

	# Load elevated centerline GeoJSON
	var elev_file: FileAccess = FileAccess.open("res://assets/m1_elevated.geojson", FileAccess.READ)
	var elev_json: String = elev_file.get_as_text()
	elev_file.close()
	parsed = JSON.parse_string(elev_json)
	if not (parsed is Dictionary):
		push_warning("Could not parse m1_elevated.geojson")
		return
	var data: Dictionary = parsed
	var feature: Dictionary = data["features"][0]
	var coords: Array = feature["geometry"]["coordinates"]  # [[lon, lat], ...]
	var elevs: Array = feature["properties"]["elevation_m"]

	var lat0_rad: float = deg_to_rad(origin_lat)
	for i in coords.size():
		var lon: float = float(coords[i][0])
		var lat: float = float(coords[i][1])
		var elev: float = 0.0
		if i < elevs.size() and elevs[i] != null:
			elev = float(elevs[i])
		var x: float = deg_to_rad(lon - origin_lon) * cos(lat0_rad) * EARTH_RADIUS_M
		var z: float = deg_to_rad(lat - origin_lat) * EARTH_RADIUS_M
		centerline.append(Vector3(x, elev, z))

	# Place car at first centerline point, snapped to road height
	if centerline.size() > 0:
		var start: Vector3 = centerline[0]
		global_position = Vector3(start.x, start.y + road_height_offset, start.z)
		if centerline.size() > 1:
			# Aim into the first bend instead of following a short first edge.
			var heading := centerline[1] - start
			for point in centerline:
				if point.distance_to(start) >= 15.0:
					heading = point - start
					break
			yaw = atan2(-heading.x, -heading.z)
		rotation = Vector3(0.0, yaw, 0.0)

func _physics_process(delta: float) -> void:
	controls.sample(speed,delta)
	speed = clampf(controls.arcade_speed(speed,accel_rate,brake_rate,friction,delta),
			-max_speed*.5,max_speed)
	var angle := steering.step(controls.steer,controls.keyboard,speed,0,0,delta)
	yaw += clampf(speed*tan(angle)/Coupe.BASE,-steer_speed,steer_speed)*delta
	panel.text = controls.hud(steering.input)
	rotation = Vector3(0.0, yaw, 0.0)

	# ---------- Motion in XZ ----------
	var forward: Vector3 = Vector3(-sin(yaw), 0.0, -cos(yaw)).normalized()
	velocity = forward * speed

	var before := global_position
	move_and_slide()
	# Sample after XZ motion so the car never trails the slope by a frame.
	global_position.y = sample_ground_height(global_position.x, global_position.z) + road_height_offset
	if coupe:
		var travel := (global_position - before).dot(forward)
		coupe.animate_wheels(travel,angle)
		effects.step(delta, speed)
	_update_visuals(delta)

func _update_visuals(delta := 0.0) -> void:
	if coupe:
		coupe.fit_to_road(road_height_offset, sample_ground_height)
	chase_camera.advance(delta, _chase_pose(), global_position + Vector3.UP, controls.pad)

func sample_terrain_height(x: float, z: float, constrain_contact := false, face_tolerance := 0.02) -> float:
	if heights.is_empty():
		return 0.0
	# Grid rows run south, opposite the local Z axis.
	var col := clampf((x - northwest.x) / spacing.x, 0, grid_size.x - 1)
	var row := clampf((northwest.y - z) / spacing.y, 0, grid_size.y - 1)
	var i := mini(int(col), grid_size.x - 2)
	var j := mini(int(row), grid_size.y - 2)
	var u := col - i
	var v := row - j
	var a := j * grid_size.x + i
	var nw := heights[a]
	var ne := heights[a + 1]
	var sw := heights[a + grid_size.x]
	var se := heights[a + grid_size.x + 1]
	var y := lerpf(lerpf(nw, ne, u), lerpf(sw, se, u), v)
	if not constrain_contact:
		return y
	# A saddle's bilinear patch can sit metres above the rendered NE-SW
	# diagonal. Keep its smooth interpolation within 2 cm of the visible face.
	var face := nw + u * (ne - nw) + v * (sw - nw)
	if u + v > 1.0:
		face = se + (1.0 - u) * (sw - se) + (1.0 - v) * (ne - se)
	return clampf(y, face - face_tolerance, face + face_tolerance)

func sample_ground_height(x: float, z: float) -> float:
	var point := Vector2(x, z)
	var best_sq := INF
	var beyond_end := 0.0
	var road_y := 0.0
	# The nearest segment need not touch the nearest vertex on unevenly
	# spaced OSM ways. Project onto every segment, including at bends.
	for i in range(1, centerline.size()):
		var a := centerline[i - 1]
		var b := centerline[i]
		var edge := Vector2(b.x - a.x, b.z - a.z)
		var length_sq := edge.length_squared()
		if length_sq == 0.0:
			continue
		var offset := point - Vector2(a.x, a.z)
		var projected := offset.dot(edge) / length_sq
		var t := clampf(projected, 0.0, 1.0)
		var distance_sq := (offset - t * edge).length_squared()
		if distance_sq < best_sq:
			best_sq = distance_sq
			road_y = lerpf(a.y, b.y, t)
			# The mesh stops at a straight cross-section at either terminus.
			beyond_end = 0.0
			if (i == 1 and projected < 0.0) or (i == centerline.size() - 1 and projected > 1.0):
				beyond_end = absf(projected - t) * sqrt(length_sq)
	var lateral := sqrt(maxf(0.0, best_sq - beyond_end * beyond_end))
	var outside := Vector2(maxf(lateral - road_half_width, 0.0), beyond_end).length()
	if heights.is_empty() or outside <= 0.0:
		return road_y
	var ground := sample_terrain_height(x, z, true)
	return lerpf(road_y, ground, smoothstep(0.0, 1.0, outside))

func _chase_pose() -> Transform3D:
	# Local +Z is behind the car. Inherit its ground height and heading.
	var eye := to_global(Vector3(0.0, camera_height - road_height_offset, camera_distance))
	if not heights.is_empty():
		eye.y = maxf(eye.y, sample_terrain_height(eye.x, eye.z, true) + 0.5)
	return Transform3D(Basis.IDENTITY, eye).looking_at(global_position + Vector3.UP)
