extends SceneTree

const Chassis := preload("res://scripts/chassis.gd")
const Arcade := preload("res://scripts/car.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func tap(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame
	await process_frame

func check_chase_pose() -> void:
	var car := current_scene.get_node("car") as Node3D
	var camera := root.get_camera_3d()
	if camera == null or not car.is_ancestor_of(camera):
		check(false, "Inactive chase camera")
		return
	var pose := camera.get_camera_transform()
	var offset := pose.origin - car.global_position
	var rear := car.global_basis.z
	rear.y = 0
	var back := offset.dot(rear.normalized())
	var aim := pose.basis.z.dot(offset.normalized())
	check(back >= 5.0 and offset.y >= 1.5, "Chase eye must clear the rear of the car")
	check(aim > 0.97, "Chase camera must face the car and road ahead")
	print("Chase eye %.2f m back, %.2f m up" % [back, offset.y])

func check_view(arcade: bool, dusk: bool) -> void:
	var world := current_scene
	var car := world.get_node("car")
	check(car is Arcade if arcade else car is Chassis, "Wrong drive mode")
	check_chase_pose()
	var mode := "ARCADE" if arcade else "CHASSIS"
	var palette := "LAST LIGHT" if dusk else "GOLD"
	var hud := ""
	for label in world.find_children("*", "Label", true, false):
		hud += label.text + "\n"
	check(mode + " · " + palette in hud, "Missing HUD mode or palette")
	var drive_hint := "F3 · chassis" if arcade else "F3 · arcade"
	var palette_hint := "F4 · Gold" if dusk else "F4 · Last Light"
	for hint in [drive_hint, palette_hint, "Space · brake"]:
		check(hint in hud, "Missing hint " + hint)
	check("Space · push" not in hud, "Stale push hint")
	if not arcade:
		for telemetry in ["Auto ", " RPM", "Boost ", "ABS ready"]:
			check(telemetry in hud, "Missing chassis telemetry " + telemetry)
	var env: Environment = world.get_node("environment").environment
	var sky := env.sky.sky_material
	if dusk:
		check(sky is ShaderMaterial and sky.shader == preload("res://assets/last_light.gdshader"), "Dusk sky")
	else:
		check(sky is ProceduralSkyMaterial and sky.sky_top_color.is_equal_approx(Color("659bd8")), "Gold sky")
	var model = car.get_node("car_mesh") if arcade else car.model
	check(model.get_node("Coachwork").material_override.get_shader_parameter("last_light") == dusk, "Coupe")
	check(env.fog_depth_end == (720.0 if dusk else 2600.0), "Fog range")
	check(is_equal_approx(env.fog_sky_affect, 0.0 if dusk else 1.0), "Fog")
	check(world.get_node("sun").light_color.is_equal_approx(Color("ff936e") if dusk else world.SUN_COLOR), "Sun")
	check(world.get_node("Roadside").material.get_shader_parameter("last_light") == dusk, "Roadside")
	var grass := world.get_node_or_null("Grass")
	if grass != null and grass.built:
		check(grass.material.get_shader_parameter("last_light") == dusk, "Grass palette")
		var eye: Vector3 = grass.material.get_shader_parameter("camera_position")
		check(eye.distance_to(root.get_camera_3d().global_position) < 0.10, "Grass follows the active chase camera")
	for group in ["terrain", "road"]:
		var mesh := world.get_node(group).find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var param := "grass_color" if group == "terrain" else "base_color"
		var gold: Color = world.GRASS_COLOR if group == "terrain" else world.ROAD_COLOR
		var dark := Color("604054" if group == "terrain" else "302748")
		check(mesh.material_override.get_shader_parameter(param).is_equal_approx(dark if dusk else gold), group)
		check(mesh.material_override.next_pass == null, group + " must stay unlined")
	print(mode, " · ", palette, " at ", car.position)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var arcade := "--arcade" in args and "--chassis" not in args
	var dusk := "--last-light" in args
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	var world := current_scene
	var first := world.get_node("car")
	var spawn: Vector3 = first.position
	var path: Array[Vector3] = []
	if arcade:
		path = first.centerline
	print("Scene ready at ", Time.get_ticks_msec(), " ms")
	if not (first is Arcade if arcade else first is Chassis):
		push_error("Incorrect launch mode")
		quit(1)
		return
	check_chase_pose()
	var grass := world.get_node_or_null("Grass")
	check(grass != null and grass.built, "Grass must build before the launch car can change")
	var grass_instances: MultiMesh = grass.multimesh if grass != null else null
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check_chase_pose()
		print("First draw at ", Time.get_ticks_msec(), " ms")
	await process_frame
	await process_frame
	check_view(arcade, dusk)
	await tap(KEY_F4)
	check_view(arcade, not dusk)
	check(world.get_node("car") == first, "F4 replaced car")
	await tap(KEY_F3)
	check_view(not arcade, not dusk)
	var second := world.get_node("car")
	if not arcade:
		path = second.centerline
	var expected := path[6].lerp(path[7], 0.2) + Vector3.UP * 0.62
	var chassis_spawn: Vector3 = root.get_camera_3d().get_parent().start.origin if arcade else spawn
	check(chassis_spawn.distance_to(expected) < 0.02, "Wrong first straight")
	var count := world.find_children("*", "StaticBody3D", true, false).size()
	await tap(KEY_F4)
	check_view(not arcade, dusk)
	check(world.get_node("car") == second, "F4 replaced second car")
	await tap(KEY_F3)
	check_view(arcade, dusk)
	check(grass_instances != null and grass.multimesh == grass_instances, "F3 rebuilt Grass")
	check(count > 0 and world.find_children("*", "StaticBody3D", true, false).size() == count, "Collision duplication")
	# Exercise the live camera after both mode and palette round trips.
	var active := world.get_node("car")
	var camera := root.get_camera_3d()
	var initial := camera.fov
	var fx = active.effects if arcade else camera.get_parent().effects
	if arcade:
		active.speed = 25.0
	else:
		active.linear_velocity = -active.global_basis.z * 25.0
	for tick in 5:
		await physics_frame
	var enabled := "--no-drift-fx" not in args
	check(fx.lines.visible == enabled, "Speed lines after F3")
	check((camera.fov > initial) == enabled, "Speed FOV after F3")
	print("Launch failures ", failures)
	quit(1 if failures else 0)
