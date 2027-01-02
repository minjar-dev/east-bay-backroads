extends SceneTree

const CarCatalog := preload("res://scripts/car_catalog.gd")
const Chassis := preload("res://scripts/chassis.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func press(event: InputEvent) -> void:
	event.pressed = true
	Input.parse_input_event(event)
	var release := event.duplicate() as InputEvent
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame
	await process_frame

func key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	return event

func button(code: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = code
	return event

func run() -> void:
	var world := preload("res://scenes/main.tscn").instantiate()
	world.set("launch_selector", true)
	root.add_child(world)
	current_scene = world
	await process_frame
	var menu = world.car_select
	var stock := world.get_node("car") as Chassis
	check(paused and menu.visible and root.disable_3d,
			"Launch must open the selector and suspend the driving scene")
	check(stock.mass == 1325.0 and stock.peak_mu == 1.10 and stock.downforce_n_per_mps2 == 1.10,
		"The stock GT Coupe chassis must retain its baseline tuning")
	check(CarCatalog.SPECS.size() == 9, "Expected nine archetypes")
	for id: String in CarCatalog.SPECS:
		var spec := CarCatalog.spec(id)
		check(spec.mass > 0 and spec.hp > 0 and spec.wheelbase > 0 and spec.radius > 0
			and spec.front_weight > 0 and spec.front_weight < 1 and spec.smoke_yield > 0, id)
		if id != CarCatalog.DEFAULT:
			check(spec.grip > stock.peak_mu and spec.downforce > stock.downforce_n_per_mps2, id + " handling")
	await press(key(KEY_RIGHT))
	check(menu.selected_id() != CarCatalog.DEFAULT, "Keyboard should move the selection")
	await press(button(JOY_BUTTON_DPAD_RIGHT))
	check(menu.selected_id() == "rally-sedan", "Controller should move the selection")
	await press(button(JOY_BUTTON_A))
	var rally := world.get_node("car") as Chassis
	check(not paused and not menu.visible and not root.disable_3d
			and rally.car_id == "rally-sedan", "Controller confirm")
	check(rally.mass == 1500 and rally.powertrain.front_share > 0, "Apply rally physics")
	await press(key(KEY_C))
	await press(key(KEY_C))
	var camera := root.get_camera_3d()
	check(camera.get_cull_mask_value(3) and not camera.get_cull_mask_value(2),
			"The driver camera should show the interior layer and hide the exterior")
	await press(button(JOY_BUTTON_START))
	check(paused and menu.visible, "Controller Start should reopen the selector")
	await press(button(JOY_BUTTON_B))
	check(not paused and world.get_node("car") == rally, "Controller cancel should resume")
	await press(key(KEY_ESCAPE))
	await press(key(KEY_RIGHT))
	await press(key(KEY_ESCAPE))
	check(not paused and world.get_node("car") == rally, "Cancel should resume the same car")
	await press(key(KEY_F6))
	check(world.get_node("car").car_id != "rally-sedan", "F6 should cycle the active car")
	print("Car select and catalog failures: ", failures)
	quit(int(failures > 0))
