extends Node3D

const Chassis := preload("res://scripts/chassis.gd")
@onready var car := get_parent() as Chassis
@onready var start := car.global_transform
var camera := Camera3D.new()
var panel := Label.new()
var effects := preload("res://scripts/drift_fx.gd").new()

func _ready() -> void:
	top_level = true
	add_child(camera)
	camera.current = true
	camera.fov = 60
	add_child(effects)
	effects.setup(camera)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	panel.position = Vector2(20, 20)
	panel.add_theme_constant_override("outline_size", 6)
	overlay.add_child(panel)
	_physics_process(0)
	reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	var speed := -car.linear_velocity.dot(car.global_basis.z)
	car.controls.sample(speed, delta)
	car.keyboard_request = car.controls.keyboard
	car.steer_request = car.controls.steer
	var forward := -car.global_basis.z
	forward.y = 0
	if forward.length_squared() > 0.001:
		camera.global_position = car.global_position - forward.normalized() * 5.5 + Vector3.UP * 1.8
		camera.look_at(car.global_position + Vector3.UP * 0.35)
	effects.step(delta, speed, car.wheels)

func _process(_delta: float) -> void:
	panel.text = "M3 tires    A/D or stick · steer    Space · push    T · spin    R · reset    F3 · arcade\n"
	panel.text += car.controls.hud(car.steering.input) + "\n"
	panel.text += "%.1f mph    steer %+.1f°    slip %+.1f°    yaw %+.1f°/s    %d Hz\n" % [
		car.linear_velocity.length()/.44704, rad_to_deg(car.steering.angle), car.sideslip_deg,
		rad_to_deg(car.angular_velocity.dot(car.global_basis.y)), Engine.physics_ticks_per_second]
	for i in 4:
		var w := car.wheels[i]
		panel.text += "%s   %4.0f N   %3.0f mm   ratio %+.2f   angle %+.1f°   grip %3.0f%%   %s\n" % [
			["FL","FR","RL","RR"][i], w.load_n, w.compression*1000, w.tire.ratio,
			w.tire.angle_deg, w.tire.utilization*100, w.tire.surface]

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_T:
			car.spin_pulse()
		KEY_R:
			car.global_transform = start
			car.reset_motion()
			effects.clear()
			car.reset_physics_interpolation()
			_physics_process(0)
			reset_physics_interpolation()
