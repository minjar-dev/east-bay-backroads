extends SceneTree

func _initialize() -> void:
	var names := ["cautious", "smooth", "early"]
	var canvas := Image.create(1280, 720, false, Image.FORMAT_RGB8)
	for i in 3:
		var source := Image.load_from_file("user://exit-%s.jpg" % names[i])
		if source.is_empty():
			push_error("Missing three-exit capture " + names[i])
			quit(1)
			return
		source.resize(427 if i < 2 else 426, 720, Image.INTERPOLATE_LANCZOS)
		canvas.blit_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), Vector2i(i * 427, 0))
	var path := "res://../docs/art/shots/carquinez/m3-traction-three-exit.png"
	var error := canvas.save_png(path)
	print(ProjectSettings.globalize_path(path))
	quit(int(error != OK))
