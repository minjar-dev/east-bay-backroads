extends CanvasLayer

signal confirmed(id: String)

const Catalog := preload("res://scripts/car_catalog.gd")
const Chassis := preload("res://scripts/chassis.gd")
const PAPER := Color("fff0d7")
const ORANGE := Color("ff962f")
const VIOLET := Color("b47afa")
const INK := Color("17111f")
const FIELD := Color("2b1a3a")

var index := 0
var at_launch := false
var dusk := false
var locked_axis := -1
var root: Control
var preview: SubViewport
var stage: Node3D
var displayed: Node3D
var title: Label
var stats: Label
var action: Button
var hints: Label
var entries: Array[Button] = []
var display_font := SystemFont.new()

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	display_font.font_names = PackedStringArray(["Barlow Condensed", "DejaVu Sans", "Arial"])
	display_font.font_weight = 800
	display_font.font_italic = true
	root = Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.draw.connect(_draw_background)
	root.resized.connect(root.queue_redraw)
	_build_list()
	_build_preview()

func _draw_background() -> void:
	var w := root.size.x
	var h := root.size.y
	root.draw_rect(Rect2(Vector2.ZERO, root.size), INK)
	root.draw_colored_polygon(PackedVector2Array([
		Vector2(w * .435, h * .04), Vector2(w, h * .04), Vector2(w, h * .81),
		Vector2(w * .37, h * .81),
	]), FIELD)
	root.draw_colored_polygon(PackedVector2Array([
		Vector2(w * .65, h * .28), Vector2(w, h * .12), Vector2(w, h * .47),
		Vector2(w * .48, h * .73),
	]), Color("532875"))
	root.draw_colored_polygon(PackedVector2Array([
		Vector2(w * .45, h * .72), Vector2(w, h * .45), Vector2(w, h * .49),
		Vector2(w * .44, h * .76),
	]), VIOLET.darkened(.20))
	root.draw_line(Vector2(w * .042, h * .148), Vector2(w * .32, h * .148), VIOLET, 3)
	root.draw_line(Vector2(w * .042, h * .91), Vector2(w * .96, h * .91), VIOLET.darkened(.45), 2)

func _place(node: Control, left: float, top: float, right: float, bottom: float) -> void:
	root.add_child(node)
	node.anchor_left = left
	node.anchor_top = top
	node.anchor_right = right
	node.anchor_bottom = bottom

func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", display_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _build_list() -> void:
	_place(_label("SELECT CAR", 39, PAPER), .042, .04, .35, .13)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	_place(list, .042, .175, .32, .85)
	for i in Catalog.ORDER.size():
		var button := Button.new()
		button.text = String(Catalog.playable(Catalog.ORDER[i]).name).to_upper()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_override("font", display_font)
		button.add_theme_font_size_override("font_size", 20)
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_choose.bind(i))
		list.add_child(button)
		entries.append(button)

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.skew = Vector2(-.13, 0)
	style.content_margin_left = 21
	style.content_margin_right = 12
	return style

func _build_preview() -> void:
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(frame, .35, .175, .99, .76)
	preview = SubViewport.new()
	preview.own_world_3d = true
	preview.transparent_bg = true
	preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	frame.add_child(preview)
	stage = Node3D.new()
	preview.add_child(stage)
	var camera := Camera3D.new()
	camera.fov = 27
	camera.set_cull_mask_value(3, false)
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(5.8, 2.75, 7.7), Vector3(0, .56, 0))
	camera.current = true
	title = _label("", 38, PAPER)
	_place(title, .455, .055, .96, .15)
	stats = _label("", 23, PAPER)
	_place(stats, .408, .766, .96, .845)
	action = Button.new()
	action.text = "DRIVE"
	action.focus_mode = Control.FOCUS_NONE
	action.add_theme_font_override("font", display_font)
	action.add_theme_font_size_override("font_size", 23)
	action.add_theme_color_override("font_color", INK)
	action.add_theme_color_override("font_hover_color", INK)
	action.add_theme_stylebox_override("normal", _button_style(ORANGE))
	action.add_theme_stylebox_override("hover", _button_style(PAPER))
	action.pressed.connect(_confirm)
	_place(action, .817, .835, .956, .892)
	hints = _label("", 16, PAPER)
	_place(hints, .042, .922, .955, .985)

func open(active_id: String, last_light: bool, launch: bool) -> void:
	at_launch = launch
	hints.text = "↑ ↓ / D-PAD   Choose     ENTER / A   Drive"
	if not launch:
		hints.text += "     ESC / B   Resume"
	dusk = last_light
	locked_axis = -1
	preview.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	show()
	get_viewport().disable_3d = true
	get_tree().paused = true
	_choose(Catalog.ORDER.find(active_id))

func selected_id() -> String:
	return Catalog.ORDER[index]

func _choose(next: int) -> void:
	index = posmod(next, Catalog.ORDER.size())
	var id := selected_id()
	var car := Catalog.playable(id)
	title.text = String(car.name).to_upper()
	stats.text = "%d HP     /     %s     /     %s KG" % [car.hp, car.drivetrain, str(int(car.mass))]
	for i in entries.size():
		var selected := i == index
		entries[i].add_theme_stylebox_override("normal", _button_style(ORANGE if selected else FIELD))
		entries[i].add_theme_stylebox_override("hover", _button_style(ORANGE if selected else Color("614182")))
		entries[i].add_theme_color_override("font_color", INK if selected else PAPER)
		entries[i].add_theme_color_override("font_hover_color", INK if selected else PAPER)
	if is_instance_valid(displayed):
		stage.remove_child(displayed)
		displayed.queue_free()
	var model := Chassis.model_for(id)
	model.last_light = dusk
	stage.add_child(model)
	displayed = model

func _dismiss() -> void:
	hide()
	preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_viewport().disable_3d = false
	get_tree().paused = false

func _confirm() -> void:
	_dismiss()
	confirmed.emit(selected_id())

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		if event.axis == locked_axis and absf(event.axis_value) < .30:
			locked_axis = -1
		elif absf(event.axis_value) >= .60 and locked_axis < 0:
			locked_axis = event.axis
			_choose(index + int(signf(event.axis_value)))
		get_viewport().set_input_as_handled()
		return
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		match event.keycode:
			KEY_UP, KEY_LEFT, KEY_W, KEY_A: _choose(index - 1)
			KEY_DOWN, KEY_RIGHT, KEY_S, KEY_D: _choose(index + 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _confirm()
			KEY_ESCAPE:
				if not at_launch:
					_dismiss()
			_: return
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT: _choose(index - 1)
			JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT: _choose(index + 1)
			JOY_BUTTON_A: _confirm()
			JOY_BUTTON_B, JOY_BUTTON_START:
				if not at_launch:
					_dismiss()
			_: return
	else:
		return
	get_viewport().set_input_as_handled()
