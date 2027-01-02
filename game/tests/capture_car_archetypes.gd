extends SceneTree

const Catalog := preload("res://scripts/car_catalog.gd")
const Chassis := preload("res://scripts/chassis.gd")
const Scene := preload("res://scenes/main.tscn")
var output := ""
var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Car captures need a rendering display")
		quit(1)
		return
	output = ProjectSettings.globalize_path("res://../docs/art/shots/cars")
	DirAccess.make_dir_recursive_absolute(output)
	var world := Scene.instantiate()
	world.start_arcade = true
	root.add_child(world)
	var arcade = world.get_node("car")
	var a: Vector3 = arcade.centerline[50]
	var b: Vector3 = arcade.centerline[51]
	arcade.transform = Transform3D(Basis.looking_at(b - a), a.lerp(b, .52) + Vector3.UP * .44)
	world._start_chassis()
	world.car_select.open("rally-sedan", false, true)
	await capture("car-select")
	world.car_select._dismiss()
	world.status.hide()
	for id in Catalog.ORDER:
		world._select_car(id)
		var car := world.get_node("car") as Chassis
		car.freeze = true
		var view := car.get_node("DriveView")
		view.set_physics_process(false)
		for overlay: CanvasLayer in view.find_children("*", "CanvasLayer", true, false):
			overlay.hide()
		var camera := root.get_camera_3d()
		var eye := car.global_transform * Vector3(5.1, 1.45, -6.0)
		camera.fov = 34
		camera.look_at_from_position(eye, car.position + Vector3.UP * .12)
		camera.reset_physics_interpolation()
		car.reset_physics_interpolation()
		world.last_light = false
		world._apply_palette()
		await capture(id + "-gold")
		world.last_light = true
		world._apply_palette()
		await capture(id + "-last-light")
		if "--profile-cars" in OS.get_cmdline_user_args() and id in [
				Catalog.DEFAULT, "rally-sedan", "supercharged-muscle"]:
			await profile(id + " Last Light")
	world.free()
	await lineup()
	quit(int(failed))

func render_wait(count: int) -> void:
	for i in count:
		await process_frame
		await RenderingServer.frame_post_draw

func capture(label: String) -> void:
	await render_wait(5)
	var shot := root.get_texture().get_image()
	var path := output.path_join(label + ".jpg")
	if shot.is_empty() or shot.save_jpg(path, .89) != OK:
		push_error("Could not capture " + label)
		failed = true
	else:
		print("Captured ", label)

func profile(label: String) -> void:
	await render_wait(12)
	var frames := PackedFloat64Array()
	var previous := Time.get_ticks_usec()
	for i in 90:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frames.append((now - previous) / 1000.0)
		previous = now
	frames.sort()
	print("%s median %.2f ms, P95 %.2f ms at %s" %
			[label, frames[frames.size() / 2], frames[ceili(.95 * frames.size()) - 1], root.size])

func lineup() -> void:
	var studio := Node3D.new()
	root.add_child(studio)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("332440")
	studio.add_child(environment)
	for i in Catalog.ORDER.size():
		var model := Chassis.model_for(Catalog.ORDER[i])
		model.position = Vector3((i % 3 - 1) * 3.35, 0.0, (i / 3 - 1) * 5.1)
		model.rotation.y = .22
		studio.add_child(model)
		var mark := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 1
		disc.bottom_radius = 1
		disc.height = .01
		mark.mesh = disc
		var matte := StandardMaterial3D.new()
		matte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		matte.albedo_color = Color("1c1427")
		mark.material_override = matte
		mark.position = model.position + Vector3.DOWN * .014
		mark.scale = Vector3(1.08, 1, 2.34)
		mark.rotation.y = model.rotation.y
		studio.add_child(mark)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16
	camera.set_cull_mask_value(3, false)
	studio.add_child(camera)
	camera.look_at_from_position(Vector3(9.5, 20, 15), Vector3(0, .15, 0))
	camera.current = true
	await capture("lineup")
