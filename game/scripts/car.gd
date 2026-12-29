extends CharacterBody3D

# Arcade driving constants (meters, seconds)
@export var accel_rate: float = 40.0      # m/s^2
@export var brake_rate: float = 60.0
@export var friction: float = 8.0
@export var max_speed: float = 25.0       # m/s (~90 km/h)
@export var steer_speed: float = 2.0      # rad/s at max speed
@export var road_height_offset: float = 1.0  # m above road surface
@export var camera_distance: float = 7.0
@export var camera_height: float = 4.0

const EARTH_RADIUS_M: float = 6_371_000.0

# Driving state
var speed: float = 0.0
var yaw: float = 0.0  # radians, 0 = facing -Z, positive = left

# Road centerline in local meters: Vector3(x_east, y_elevation, z_north)
var centerline: Array[Vector3] = []

func _ready() -> void:
    # Load road origin from metadata JSON
    var meta_file: FileAccess = FileAccess.open("res://assets/m1_road_meta.json", FileAccess.READ)
    var meta_json: String = meta_file.get_as_text()
    meta_file.close()
    var parse = JSON.parse(meta_json)
    if typeof(parse) != TYPE_ARRAY or parse.size() < 1:
        push_warning("Could not parse m1_road_meta.json")
        return
    var meta: Dictionary = parse[0]
    var origin_lat: float = float(meta["origin_lat"])
    var origin_lon: float = float(meta["origin_lon"])

    # Load elevated centerline GeoJSON
    var elev_file: FileAccess = FileAccess.open("res://assets/m1_elevated.geojson", FileAccess.READ)
    var elev_json: String = elev_file.get_as_text()
    elev_file.close()
    parse = JSON.parse(elev_json)
    if typeof(parse) != TYPE_ARRAY or parse.size() < 1:
        push_warning("Could not parse m1_elevated.geojson")
        return
    var data: Dictionary = parse[0]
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
        yaw = 0.0
        rotation = Vector3(0.0, yaw, 0.0)

    # Chase camera offset
    var pivot: Node3D = get_node("camera_pivot")
    var cam: Camera3D = pivot.get_node("chase_camera")
    var cam_t: Transform3D = cam.transform
    cam_t.origin = Vector3(0.0, camera_height, -camera_distance)
    cam.transform = cam_t

func _physics_process(delta: float) -> void:
    # ---------- Input ----------
    var accel: float = 0.0
    if Input.is_key_pressed(KEY_W):
        accel += 1.0
    if Input.is_key_pressed(KEY_S):
        accel -= 1.0

    var steer_input: float = 0.0
    if Input.is_key_pressed(KEY_D):
        steer_input += 1.0   # intend right
    if Input.is_key_pressed(KEY_A):
        steer_input -= 1.0   # intend left

    # ---------- Speed (arcade) ----------
    var engine: float = accel * accel_rate
    var drag: float = (1.0 - abs(accel)) * friction
    speed += (engine - drag) * delta
    speed = clamp(speed, -max_speed * 0.5, max_speed)

    # ---------- Yaw (steering scales with speed) ----------
    var steer_factor: float = 0.0
    if max_speed > 0:
        steer_factor = abs(speed) / max_speed
    # positive yaw = left turn (forward.x = -sin(yaw)); D/right decreases yaw
    yaw -= steer_input * steer_speed * steer_factor * delta
    rotation = Vector3(0.0, yaw, 0.0)

    # ---------- Motion in XZ ----------
    var forward: Vector3 = Vector3(-sin(yaw), 0.0, -cos(yaw)).normalized()
    var motion: Vector3 = forward * speed * delta

    # ---------- Snap to road height ----------
    var road_y: float = sample_road_height(global_position.x, global_position.z)
    motion.y = (road_y + road_height_offset - global_position.y)

    move_and_slide(motion)

    # ---------- Chase camera ----------
    _update_camera(delta)

func sample_road_height(x: float, z: float) -> float:
    if centerline.is_empty():
        return 0.0

    # Nearest centerline point by (x, z)
    var best_idx: int = 0
    var best_dist: float = 1e18
    for i in centerline.size():
        var dx: float = centerline[i].x - x
        var dz: float = centerline[i].z - z
        var d: float = dx * dx + dz * dz
        if d < best_dist:
            best_dist = d
            best_idx = i

    # Project onto adjacent segments; pick the segment whose closest point is nearest
    var best_y: float = centerline[best_idx].y
    var best_seg_dist: float = 1e18
    for seg_start in [best_idx - 1, best_idx]:
        if seg_start < 0 or seg_start >= centerline.size() - 1:
            continue
        var a: Vector3 = centerline[seg_start]
        var b: Vector3 = centerline[seg_start + 1]
        var seg_x: float = b.x - a.x
        var seg_z: float = b.z - a.z
        var seg_len_sq: float = seg_x * seg_x + seg_z * seg_z
        if seg_len_sq < 0.0001:
            continue
        var t: float = ((x - a.x) * seg_x + (z - a.z) * seg_z) / seg_len_sq
        t = clamp(t, 0.0, 1.0)
        var px: float = a.x + t * seg_x
        var pz: float = a.z + t * seg_z
        var d: float = (px - x) * (px - x) + (pz - z) * (pz - z)
        if d < best_seg_dist:
            best_seg_dist = d
            best_y = a.y + t * (b.y - a.y)

    return best_y

func _update_camera(delta: float) -> void:
    var pivot: Node3D = get_node("camera_pivot")
    var cam: Camera3D = pivot.get_node("chase_camera")

    # Pivot follows car exactly
    pivot.global_position = global_position

    # Target camera position: behind and above car
    var forward: Vector3 = Vector3(-sin(yaw), 0.0, -cos(yaw)).normalized()
    var target_pos: Vector3 = global_position + Vector3(0.0, camera_height, 0.0) - forward * camera_distance

    # Smoothly lerp camera, aim at car
    cam.global_position = cam.global_position.lerp(target_pos, 0.15)
    cam.look_at(global_position + Vector3(0.0, 1.0, 0.0))
