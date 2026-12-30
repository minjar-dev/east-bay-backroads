extends SceneTree

const Tire := preload("res://scripts/tire.gd")
const OUT := "res://../docs/art/shots/carquinez/"

func _initialize() -> void:
	var csv := "slip_angle_deg,normalized_lateral_force\n"
	for degrees in range(-90, 91):
		csv += "%d,%.6f\n" % [degrees, Tire.demand(0, degrees).y]
	var raw := FileAccess.open(OUT + "m3-traction-curve.csv", FileAccess.WRITE)
	raw.store_string(csv)
	var image := Image.create(1280, 720, false, Image.FORMAT_RGBA8)
	image.fill(Color("16131f"))
	# Plot area x=100..1210, y=70..640. Draw grid and axes.
	for degrees in range(-90, 91, 15):
		var x := int(remap(degrees, -90, 90, 100, 1210))
		_line(image, Vector2i(x, 70), Vector2i(x, 640), Color("343044"))
	for tenth in range(-10, 11, 2):
		var y := int(remap(tenth / 10.0, 1, -1, 70, 640))
		_line(image, Vector2i(100, y), Vector2i(1210, y), Color("343044"))
	_line(image, Vector2i(100, 355), Vector2i(1210, 355), Color("d7cee8"))
	_line(image, Vector2i(655, 70), Vector2i(655, 640), Color("d7cee8"))
	var previous := Vector2i.ZERO
	for degrees in range(-90, 91):
		var force := Tire.demand(0, degrees).y
		var point := Vector2i(int(remap(degrees, -90, 90, 100, 1210)), int(remap(force, 1, -1, 70, 640)))
		if degrees > -90: _line(image, previous, point, Color("f0a43a"), 3)
		previous = point
	for knot: Vector2 in Tire.LAT:
		for sign_value in [-1.0, 1.0]:
			var point := Vector2i(int(remap(knot.x * sign_value, -90, 90, 100, 1210)),
					int(remap(-knot.y * sign_value, 1, -1, 70, 640)))
			_circle(image, point, 5, Color("55a9d6"))
	for marker in [8, 15, 25, 35, 45]:
		var x := int(remap(marker, -90, 90, 100, 1210))
		_line(image, Vector2i(x, 70), Vector2i(x, 640), Color(1, 1, 1, .22))
		var xn := int(remap(-marker, -90, 90, 100, 1210))
		_line(image, Vector2i(xn, 70), Vector2i(xn, 640), Color(1, 1, 1, .22))
	# SVG rasterization supplies crisp labels in the committed PNG.
	image.load_svg_from_string(_svg())
	image.save_png(OUT + "m3-traction-curve.png")
	print("Curve samples 181, knots %d, revision M3-S3 tire-v2" % Tire.LAT.size())
	quit()

func _svg() -> String:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="720">'
	svg += '<rect width="1280" height="720" fill="#16131f"/>'
	for degrees in range(-90, 91, 15):
		var x := remap(degrees, -90, 90, 100, 1210)
		svg += '<line x1="%.1f" y1="70" x2="%.1f" y2="640" stroke="#343044"/>' % [x, x]
	for tenth in range(-10, 11, 2):
		var y := remap(tenth / 10.0, 1, -1, 70, 640)
		svg += '<line x1="100" y1="%.1f" x2="1210" y2="%.1f" stroke="#343044"/>' % [y, y]
	for marker in [-45, -35, -25, -15, -8, 8, 15, 25, 35, 45]:
		var x := remap(marker, -90, 90, 100, 1210)
		svg += '<line x1="%.1f" y1="70" x2="%.1f" y2="640" stroke="#ffffff" stroke-opacity=".22"/>' % [x, x]
	var points := ""
	for degrees in range(-90, 91):
		points += "%.1f,%.1f " % [remap(degrees, -90, 90, 100, 1210), remap(Tire.demand(0, degrees).y, 1, -1, 70, 640)]
	svg += '<polyline points="%s" fill="none" stroke="#f0a43a" stroke-width="3"/>' % points
	for knot: Vector2 in Tire.LAT:
		for sign_value in [-1.0, 1.0]:
			var x := remap(knot.x * sign_value, -90, 90, 100, 1210)
			var y := remap(-knot.y * sign_value, 1, -1, 70, 640)
			svg += '<circle cx="%.1f" cy="%.1f" r="5" fill="#55a9d6"/>' % [x, y]
	svg += '<g fill="#eee8f5" font-family="sans-serif">'
	svg += '<text x="420" y="35" font-size="24">M3-S3 tire-v2 · pure lateral force · dry asphalt</text>'
	svg += '<text x="540" y="700" font-size="20">slip angle (degrees)</text>'
	svg += '<text x="12" y="55" font-size="18">normalized</text><text x="12" y="78" font-size="18">lateral force</text>'
	for degrees in [-90, -45, 0, 45, 90]:
		svg += '<text x="%.1f" y="665" font-size="16">%d</text>' % [remap(degrees, -90, 90, 100, 1210) - 10, degrees]
	for value in [-1.0, -.5, 0.0, .5, 1.0]:
		svg += '<text x="58" y="%.1f" font-size="15">%.1f</text>' % [remap(value, 1, -1, 70, 640) + 5, value]
	return svg + '</g></svg>'

func _line(image: Image, a: Vector2i, b: Vector2i, color: Color, width := 1) -> void:
	var points := Geometry2D.bresenham_line(a, b)
	for point in points:
		for dx in range(-width / 2, width / 2 + 1):
			for dy in range(-width / 2, width / 2 + 1):
				var p := point + Vector2i(dx, dy)
				if Rect2i(Vector2i.ZERO, image.get_size()).has_point(p): image.set_pixelv(p, color)

func _circle(image: Image, center: Vector2i, radius: int, color: Color) -> void:
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			if x * x + y * y <= radius * radius: image.set_pixelv(center + Vector2i(x, y), color)
