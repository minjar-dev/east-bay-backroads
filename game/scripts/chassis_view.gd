extends Node3D

const Chassis := preload("res://scripts/chassis.gd")
@onready var car := get_parent() as Chassis
@onready var start := car.global_transform
var camera := preload("res://scripts/drive_camera.gd").new()
var panel := Label.new()
var effects := preload("res://scripts/drift_fx.gd").new()
var feedback := preload("res://scripts/traction_feedback.gd").new()
var tire_audio := preload("res://scripts/traction_audio.gd").new()
var traction_hud := preload("res://scripts/traction_hud.gd").new()
@export_range(0, 1, .05) var rumble_strength := 1.0
const Catalog := preload("res://scripts/car_catalog.gd")

func _ready() -> void:
	top_level = true
	camera.transform = global_transform.affine_inverse() * _chase_pose()
	add_child(camera)
	camera.bind(car.model, car.get_rid())
	camera.current = true
	camera.fov = 60
	add_child(effects)
	effects.setup(camera)
	var smoke_id := "current-coupe" if car.car_id == Catalog.DEFAULT else car.car_id
	effects.configure_smoke(smoke_id, car.mass, Catalog.playable(car.car_id).kw)
	add_child(tire_audio)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	panel.position = Vector2(20, 47)
	panel.add_theme_constant_override("outline_size", 6)
	overlay.add_child(panel)
	traction_hud.position = Vector2(1128, 48)
	traction_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	traction_hud.visible = "--no-traction-hud" not in OS.get_cmdline_user_args()
	if "--no-traction-rumble" in OS.get_cmdline_user_args():
		rumble_strength = 0
	overlay.add_child(traction_hud)
	_physics_process(0)
	reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	var speed := -car.linear_velocity.dot(car.global_basis.z)
	car.controls.sample(speed, delta, car.linear_velocity.slide(Vector3.UP).length())
	car.keyboard_request = car.controls.keyboard
	car.steer_request = car.controls.steer
	update_feedback(delta, speed)

func update_feedback(delta: float, speed: float) -> void:
	camera.advance(delta, _chase_pose(), car.global_position + Vector3.UP * 0.35, car.controls.pad)
	effects.step(delta, speed, car.wheels, car.powertrain.front_share, car.global_basis)
	feedback.step(car.wheels, delta)
	if "--no-tire-audio" not in OS.get_cmdline_user_args():
		tire_audio.step(feedback, speed, delta)
	for i in 4:
		traction_hud.values[i] = car.wheels[i].tire.utilization
		traction_hud.colors[i] = feedback.utilization_color(traction_hud.values[i])
	traction_hud.peak = feedback.peak_hold
	traction_hud.queue_redraw()
	if car.abs_active() and car.controls.pad >= 0:
		Input.start_joy_vibration(car.controls.pad, .18, .35, .06)
	elif car.controls.pad >= 0 and rumble_strength > 0:
		Input.start_joy_vibration(car.controls.pad, feedback.low_motor * rumble_strength,
				feedback.high_motor * rumble_strength, .06)

func _chase_pose() -> Transform3D:
	var rear := car.global_basis.z
	rear.y = 0
	if rear.length_squared() <= 0.001:
		if camera.is_inside_tree():
			return camera.global_transform
		rear = car.global_basis.x.cross(Vector3.UP)
	var eye := car.global_position + rear.normalized() * 5.5 + Vector3.UP * 1.8
	return Transform3D(Basis.IDENTITY, eye).looking_at(car.global_position + Vector3.UP * 0.35)

func _process(_delta: float) -> void:
	panel.text = "M · auto/manual    Q/E · shift\n"
	var p := car.powertrain
	var braking_abs := car.abs_active()
	panel.modulate = Color(1.0,.66,.28) if braking_abs else Color.WHITE
	var gear := "R" if car.controls.reverse else str(p.gear)
	panel.text += "%s %s    %d RPM    Boost %3.0f%%    %s\n" % [
		"Auto" if p.automatic else "Manual", gear, p.rpm, p.boost*100,
		"ABS PULSE" if braking_abs else ("ABS ready" if p.abs_enabled else "ABS off")]
	panel.text += car.controls.hud(car.steering.input) + "\n"
	panel.text += "%.1f mph    steer %+.1f°    slip %+.1f°    yaw %+.1f°/s    %d Hz\n" % [
		car.linear_velocity.length()/.44704, rad_to_deg(car.steering.angle), car.sideslip_deg,
		rad_to_deg(car.angular_velocity.dot(car.global_basis.y)), Engine.physics_ticks_per_second]
	for i in 4:
		var w := car.wheels[i]
		panel.text += "%s   %4.0f N   %3.0f mm   ratio %+.2f   angle %+.1f°   grip %3.0f%%   %s\n" % [
			["FL","FR","RL","RR"][i], w.load_n, w.compression*1000, w.tire.ratio,
			w.tire.angle_deg, w.tire.utilization*100, w.tire.surface]

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var p := car.powertrain
	if event is InputEventJoypadButton and event.device == car.controls.pad:
		match event.button_index:
			JOY_BUTTON_DPAD_UP:
				p.automatic = not p.automatic
			JOY_BUTTON_LEFT_SHOULDER:
				_shift(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				_shift(1)
	elif event is InputEventKey:
		_handle_key(event.keycode)

func _shift(direction: int) -> void:
	if not car.powertrain.automatic and not car.controls.reverse:
		car.powertrain.shift(direction)

func _handle_key(key: Key) -> void:
	match key:
		KEY_M:
			car.powertrain.automatic = not car.powertrain.automatic
		KEY_Q:
			_shift(-1)
		KEY_E:
			_shift(1)
		KEY_T:
			car.spin_pulse()
		KEY_R:
			car.global_transform = start
			car.reset_motion()
			effects.clear()
			camera.center()
			car.reset_physics_interpolation()
			_physics_process(0)
			reset_physics_interpolation()
