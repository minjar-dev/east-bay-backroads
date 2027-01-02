extends Camera3D

signal view_changed

enum View { CHASE, HOOD, DRIVER_EYE }

const VIEW_NAMES := ["Chase", "Hood", "Driver eye"]
const HOOD_MOUNT := Vector3(0.0, 1.04, 1.06)
const DRIVER_EYE_MOUNT := Vector3(0.33, 1.17, -0.34)
const Coupe := preload("res://scripts/coupe.gd")
const COUPE_RENDER_LAYER := 2
const INTERIOR_RENDER_LAYER := 3
const STICK_DEAD_ZONE := 0.18
const STICK_SPEED := 2.6  # radians per second at full tilt
const MOUSE_SENSITIVITY := 0.006  # radians per screen pixel
const RETURN_DELAY := 1.05
const RETURN_RATE := 2.67
const LOOK_PITCH_LIMIT := PI * 0.22

var _view := View.CHASE
var _coachwork: Node3D
var _hood_mount := HOOD_MOUNT
var _driver_mount := DRIVER_EYE_MOUNT
var _vehicle_rid := RID()
var _terrain_height := Callable()
var _pad := -1
var _dragging := false
var _look := Vector2.ZERO
var _idle_remaining := 0.0
var _cut := false

func bind(model: Node3D, vehicle_rid := RID(), terrain_height := Callable()) -> void:
	_coachwork = model.get_node("Coachwork") as Node3D
	if model is Coupe:
		_hood_mount = model.hood_mount
		_driver_mount = model.driver_mount
	set_cull_mask_value(INTERIOR_RENDER_LAYER, false)
	_vehicle_rid = vehicle_rid
	_terrain_height = terrain_height
	# Exclude only the exterior of the player car from the driver-eye camera.
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.get_layer_mask_value(INTERIOR_RENDER_LAYER):
			continue
		mesh.set_layer_mask_value(1, false)
		mesh.set_layer_mask_value(COUPE_RENDER_LAYER, true)

func view_name() -> String:
	return VIEW_NAMES[_view]

func center() -> void:
	_look = Vector2.ZERO
	_idle_remaining = 0.0
	_dragging = false

func advance(delta: float, chase: Transform3D, target: Vector3, pad: int) -> void:
	_pad = pad
	var stick := Vector2.ZERO
	if _pad >= 0:
		stick = Vector2(Input.get_joy_axis(_pad, JOY_AXIS_RIGHT_X),
				Input.get_joy_axis(_pad, JOY_AXIS_RIGHT_Y))
	var strength := stick.length()
	if strength > STICK_DEAD_ZONE:
		var travel := remap(minf(strength, 1.0), STICK_DEAD_ZONE, 1.0, 0.0, 1.0)
		_turn(-stick.normalized() * (travel * STICK_SPEED * delta))
	elif not _dragging and _look != Vector2.ZERO:
		var return_time := maxf(delta - _idle_remaining, 0.0)
		_idle_remaining = maxf(_idle_remaining - delta, 0.0)
		_look *= exp(-RETURN_RATE * return_time)
		if _look.length_squared() < 0.000001:
			_look = Vector2.ZERO

	if _view == View.CHASE:
		global_transform = chase if _look == Vector2.ZERO else _orbit_pose(chase, target)
	else:
		global_transform = _mounted_pose()
	if _cut:
		set_cull_mask_value(COUPE_RENDER_LAYER, _view != View.DRIVER_EYE)
		set_cull_mask_value(INTERIOR_RENDER_LAYER, _view == View.DRIVER_EYE)
		reset_physics_interpolation()
		_cut = false

func _unhandled_input(event: InputEvent) -> void:
	if not is_current():
		return
	if event is InputEventKey and event.keycode == KEY_C and event.pressed and not event.echo:
		_cycle_view()
	elif event is InputEventJoypadButton and event.device == _pad \
			and event.button_index == JOY_BUTTON_RIGHT_STICK and event.pressed:
		_cycle_view()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		_dragging = event.pressed
		_idle_remaining = RETURN_DELAY
	elif event is InputEventMouseMotion and _dragging:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_turn(-event.screen_relative * MOUSE_SENSITIVITY)
		else:
			_dragging = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and _dragging:
		_dragging = false
		_idle_remaining = RETURN_DELAY

func _cycle_view() -> void:
	if _coachwork == null:
		return
	_view = ((_view + 1) % VIEW_NAMES.size()) as View
	center()
	_cut = true
	view_changed.emit()
	get_viewport().set_input_as_handled()

func _turn(amount: Vector2) -> void:
	_look.x = wrapf(_look.x + amount.x, -PI, PI)
	_look.y = clampf(_look.y + amount.y, -LOOK_PITCH_LIMIT, LOOK_PITCH_LIMIT)
	_idle_remaining = RETURN_DELAY

func _orbit_pose(chase: Transform3D, target: Vector3) -> Transform3D:
	var boom := chase.origin - target
	var flat := Vector3(boom.x, 0.0, boom.z)
	var elevation := atan2(boom.y, flat.length()) - _look.y
	elevation = clampf(elevation, deg_to_rad(5.0), deg_to_rad(75.0))
	var rear := flat.normalized().rotated(Vector3.UP, _look.x)
	var eye := target + (rear * cos(elevation) + Vector3.UP * sin(elevation)) * boom.length()
	if _terrain_height.is_valid():
		eye.y = maxf(eye.y, float(_terrain_height.call(eye.x, eye.z)) + 0.5)
	elif _vehicle_rid.is_valid():
		# Only the moving orbit reads collisions. The chase pose stays exact at rest.
		var ray := PhysicsRayQueryParameters3D.create(target, eye, 0xffffffff, [_vehicle_rid])
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			var distance := target.distance_to(hit.position)
			eye = target + target.direction_to(eye) * maxf(0.25, distance - 0.20)
	return Transform3D(Basis.IDENTITY, eye).looking_at(target)

func _mounted_pose() -> Transform3D:
	# The coupe mesh faces local +Z, while a Camera3D looks down local -Z.
	var eye := _hood_mount if _view == View.HOOD else _driver_mount
	var pitch := _look.y - deg_to_rad(3.0) if _view == View.HOOD else _look.y
	var aim := Basis(Vector3.UP, PI + _look.x) * Basis(Vector3.RIGHT, pitch)
	return _coachwork.global_transform * Transform3D(aim, eye)
