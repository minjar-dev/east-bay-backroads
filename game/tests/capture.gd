extends SceneTree

func _initialize() -> void:
	capture.call_deferred()

func capture() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or args[0] not in ["before", "cel", "smooth", "chase"]:
		push_error("Expected -- before|cel|smooth|chase")
		quit(1)
		return
	var label := args[0]
	var scene := load("res://scenes/main.tscn") as PackedScene
	var world := scene.instantiate()
	world.set("use_cel_shader", label != "smooth")
	world.start_arcade = true
	root.add_child(world)
	world.get_node("car").set_physics_process(false)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.position = Vector3(307.56, 61.35, 86.82)
	camera.look_at(Vector3(324, 56.8, 82.1))
	camera.current = label != "chase"
	for i in 8:
		await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../docs/art/shots/carquinez/m2-3b-%s.jpg" % label)
	quit(root.get_texture().get_image().save_jpg(path, 0.96))
