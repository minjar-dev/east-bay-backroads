extends Node3D

const Chassis := preload("res://scripts/chassis.gd")
@onready var car := get_parent() as Chassis
@onready var start := car.global_transform
var camera := Camera3D.new()
var panel := Label.new()

func _ready() -> void:
	top_level = true
	add_child(camera)
	camera.current = true
	camera.fov = 60
	var overlay := CanvasLayer.new()
	add_child(overlay)
	panel.position = Vector2(20, 20)
	panel.add_theme_constant_override("outline_size", 6)
	overlay.add_child(panel)
	_physics_process(0)
	reset_physics_interpolation()

func _physics_process(_delta: float) -> void:
	var forward := -car.global_basis.z
	forward.y = 0
	if forward.length_squared() > 0.001:
		camera.global_position = car.global_position - forward.normalized() * 5.5 + Vector3.UP * 1.8
		camera.look_at(car.global_position + Vector3.UP * 0.35)

func _process(_delta: float) -> void:
	panel.text = "M3 suspension     Space · coast impulse     R · reset     F3 · restart arcade\n"
	panel.text += "%.1f m/s    pitch %+.2f°    roll %+.2f°    %d Hz\n" % [
		car.linear_velocity.length(), car.rotation_degrees.x, car.rotation_degrees.z,
		Engine.physics_ticks_per_second]
	for i in 4:
		var w := car.wheels[i]
		panel.text += "%s    %4.0f N    %3.0f mm    %+.2f m/s    %s\n" % [
			["FL", "FR", "RL", "RR"][i], w.load_n, w.compression * 1000,
			w.compression_speed, "contact" if w.contact else "air"]

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_SPACE:
			car.apply_central_impulse(-car.global_basis.z * car.mass * 5.0)
		KEY_R:
			car.global_transform = start
			car.linear_velocity = Vector3.ZERO
			car.angular_velocity = Vector3.ZERO
			car.reset_physics_interpolation()
			_physics_process(0)
			reset_physics_interpolation()
