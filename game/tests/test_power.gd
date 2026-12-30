extends SceneTree

const Chassis := preload("res://scripts/chassis.gd")
func _initialize() -> void:
	run.call_deferred()

func press(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)

func tap(key: Key) -> void:
	press(key,true)
	await process_frame
	press(key,false)
	for tick in 30:
		await physics_frame

func run() -> void:
	var world := preload("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	press(KEY_F3,true)
	await process_frame
	press(KEY_F3,false)
	for i in 120:
		await physics_frame
	var car := world.get_node("car") as Chassis
	var start := car.position
	for id in Input.get_connected_joypads():
		print(Input.get_joy_name(id))
	press(KEY_W,true)
	for tick in 180:
		await physics_frame
	var moving := -car.linear_velocity.dot(car.global_basis.z)
	print("Powered speed ", moving, " m/s travel ",car.position.distance_to(start))
	press(KEY_W,false)
	press(KEY_SPACE,true)
	for tick in 480:
		await physics_frame
	var stopped := car.linear_velocity.length()
	print("Held brake speed ",stopped," m/s")
	press(KEY_SPACE,false)
	press(KEY_V,true)
	for tick in 120:
		await physics_frame
	var backing := -car.linear_velocity.dot(car.global_basis.z)
	print("Reverse speed ",backing," m/s")
	press(KEY_V,false)
	await tap(KEY_R)
	await tap(KEY_M)
	await tap(KEY_E)
	var manual := not car.powertrain.automatic and car.powertrain.gear == 2
	await tap(KEY_Q)
	manual = manual and car.powertrain.gear == 1
	await tap(KEY_M)
	print("Manual shifts and auto return: ", manual and car.powertrain.automatic)
	var passed := moving > 3 and stopped < .35 and backing < -.5
	quit(0 if passed and manual and car.powertrain.automatic else 1)
