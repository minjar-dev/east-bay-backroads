extends SceneTree

# Reproducible California Gold review frames. Route © OpenStreetMap contributors.
const Chassis := preload("res://scripts/chassis.gd")
var world: Node
var car: Chassis
var path: Array[Vector3]
var direction: Vector3
var start_position: Vector3

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() == "headless" or root.size != Vector2i(1280, 720):
		push_error("Use a rendered 1280x720 window")
		quit(1)
		return
	world = preload("res://scenes/main.tscn").instantiate()
	world.start_arcade = true
	root.add_child(world)
	var arcade = world.get_node("car")
	path = arcade.centerline
	direction = (path[351] - path[350]).normalized()
	start_position = path[350] + direction * 4 + Basis.looking_at(direction).y * .50
	world._start_chassis()
	car = world.get_node("car")
	world.status.hide()
	var view = root.get_camera_3d().get_parent()
	view.panel.hide()
	await capture_state("loaded", 6, 20, 1, .85)
	await capture_state("breakaway", 9.5, 22, 1, .98)
	await capture_state("slide", 23, 25, 8, .98)
	# The same 23-degree replay, half a second after its catch.
	await setup_state(23, 25)
	var caught := false
	for tick in 300:
		car.steer_request = clampf(-car.sideslip_deg / 10.0, -1, 1)
		car.controls.pedals(.35, 0, false, false, false, false, false, 25, 1.0 / 120)
		await physics_frame
		if not caught and absf(car.sideslip_deg) < 3:
			caught = true
			for hold in 60:
				await physics_frame
			break
	await save("recovered")
	quit()

func setup_state(angle: float, speed: float, target_use := -1.0) -> void:
	var pose := Transform3D(Basis.looking_at(direction) * Basis(Vector3.UP, deg_to_rad(angle)), start_position)
	car.global_transform = pose
	car.linear_velocity = direction * speed
	car.angular_velocity = Vector3(0, -deg_to_rad(angle) * .5, 0)
	for w in car.wheels:
		w.tire.omega = speed / Chassis.Coupe.R
		w.tire.filtered = Chassis.Tire.demand(0, angle)
		if target_use >= 0:
			w.tire.filtered *= target_use / maxf(w.tire.filtered.length(), .001)
	car.reset_physics_interpolation()
	await physics_frame

func capture_state(name: String, angle: float, speed: float, ticks: int, target_use: float) -> void:
	await setup_state(angle, speed, target_use)
	for tick in ticks:
		await physics_frame
	await save(name)

func save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var file := "res://../docs/art/shots/carquinez/m3-traction-%s.png" % name
	var image := root.get_texture().get_image()
	if image.save_png(file) != OK:
		push_error("Failed " + file)
	var telemetry := "speed_mps=%.3f\nchassis_sideslip_deg=%.3f\n" % [car.linear_velocity.length(), car.sideslip_deg]
	for i in 4:
		telemetry += "%s angle_deg=%.3f utilization=%.4f\n" % [["FL", "FR", "RL", "RR"][i], car.wheels[i].tire.angle_deg, car.wheels[i].tire.utilization]
	var sidecar := FileAccess.open(file.trim_suffix(".png") + ".txt", FileAccess.WRITE)
	sidecar.store_string(telemetry + "attribution=© OpenStreetMap contributors\n")
	print(name, " ", telemetry.replace("\n", " "))
