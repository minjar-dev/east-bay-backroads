extends SceneTree

# Run unchanged on 071b583 and the new branch. Use the benchmark camera.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://scenes/main.tscn").instantiate()
	world.set("start_arcade", true)
	root.add_child(world)
	var arcade := world.get_node("car")
	var a: Vector3 = arcade.centerline[350]
	var b: Vector3 = arcade.centerline[351]
	arcade.transform = Transform3D(Basis.looking_at(b - a), a + Vector3.UP * 0.5)
	world._start_chassis()
	var car := world.get_node("car") as RigidBody3D
	car.freeze = true
	car.reset_physics_interpolation()
	var camera := root.get_camera_3d()
	print("Chase ", camera.global_transform, " FOV ", camera.fov)
	for i in 12:
		await RenderingServer.frame_post_draw
	var name := "last-light" if world.last_light else "gold"
	var shot := root.get_texture().get_image()
	quit(shot.save_png("res://../chase-%s.png" % name))
