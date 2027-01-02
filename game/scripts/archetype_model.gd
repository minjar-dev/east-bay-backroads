extends "res://scripts/coupe.gd"

# Positive Z is the nose. Each set gives body half dimensions, deck heights
# (tail, belt, nose), roof height, and the Z coordinates of the glass and roof edges.
const ROADSTER := {
	"size": Vector2(.82, 1.97), "deck": Vector3(.66, .71, .57), "roof": 1.13,
	"glass": Vector4(-.74, -.53, .25, .62), "paint": Color("b4b1c3"), "rim": Color("d8d2c5"),
}
const RALLY := {
	"size": Vector2(.88, 2.25), "deck": Vector3(.83, .89, .74), "roof": 1.43,
	"glass": Vector4(-1.42, -1.03, .34, 1.04), "paint": Color("315fbf"), "rim": Color("c89a50"),
}
const MUSCLE := {
	"size": Vector2(.95, 2.40), "deck": Vector3(.79, .89, .75), "roof": 1.29,
	"glass": Vector4(-1.77, -1.01, -.21, .58), "paint": Color("294e3a"), "rim": Color("a68a68"),
}
const STYLES := {
	"light-roadster": ROADSTER,
	"rally-sedan": RALLY,
	"supercharged-muscle": MUSCLE,
	"sport-sedan": {
		"size": Vector2(.94, 2.37), "deck": Vector3(.81, .91, .73), "roof": 1.40,
		"glass": Vector4(-1.52, -1.01, .31, .98), "paint": Color("dcd8c3"), "rim": Color("4b4656"),
	},
	"rear-engine-sports": {
		"size": Vector2(.88, 2.13), "deck": Vector3(.67, .79, .57), "roof": 1.26,
		"glass": Vector4(-1.69, -.79, .23, .86), "paint": Color("c99538"), "rim": Color("b8af98"),
	},
	"v8-sports": {
		"size": Vector2(.93, 2.26), "deck": Vector3(.70, .74, .49), "roof": 1.18,
		"glass": Vector4(-1.62, -.90, -.10, .77), "paint": Color("363341"), "rim": Color("a9a3aa"),
	},
	"classic-pony": {
		"size": Vector2(.91, 2.36), "deck": Vector3(.75, .86, .71), "roof": 1.28,
		"glass": Vector4(-1.8, -1.03, -.19, .58), "paint": Color("bd6b44"), "rim": Color("9b8376"),
	},
	"luxury-muscle": {
		"size": Vector2(.96, 2.46), "deck": Vector3(.90, .95, .76), "roof": 1.45,
		"glass": Vector4(-1.48, -1.03, .24, .96), "paint": Color("6c7585"), "rim": Color("929ca3"),
	},
}
const CREAM := Color("ebd6a0")
const TAIL_RED := Color("cf3849")
const TRIM := Color("282638")
var id: String
var paint: Color
var deck: Vector3
var roof: float
var glass: Vector4
var size: Vector2

func _init(car_id: String, spec: Dictionary) -> void:
	id = car_id
	var style: Dictionary = STYLES[id]
	paint = style.paint
	deck = style.deck
	roof = style.roof
	glass = style.glass
	size = style.size
	rim_color = style.rim
	wheelbase = spec.wheelbase
	tire_radius = spec.radius
	track = spec.track
	driver_mount = Vector3(.35, roof - .12, glass.z - .32)
	hood_mount = Vector3(0, deck.y + .15, glass.w + .24)

func _body() -> void:
	var arch_radius := tire_radius + .052
	var stations: Array[float] = [-size.y, -size.y + .17, glass.x, glass.w,
			0.0, size.y - .22, size.y]
	for axle in [-1, 1]:
		for i in 13:
			stations.append(axle * wheelbase / 2 + arch_radius * cos(i * PI / 12))
		for edge in [-1, 1]:
			stations.append(axle * wheelbase / 2 + edge * (arch_radius + .007))
	stations.sort()
	for side in [-1, 1]:
		var previous := _profile(stations[0], side)
		for z in stations.slice(1):
			if is_equal_approx(previous[0].z, z):
				continue
			var next := _profile(z, side)
			for j in range(previous.size() - 1):
				var color := TRIM if j == 0 else paint
				if j == 4 and id == "supercharged-muscle":
					color = CREAM
				_quad(previous[j], previous[j + 1], next[j + 1], next[j], color,
						Vector3(side, 1 if j > 1 else .05, 0))
			previous = next
		_door(side)
		if id == "light-roadster":
			_open_cockpit(side)
		else:
			_hardtop(side)
	_fascia(1)
	_fascia(-1)
	_details()

func _profile(z: float, side: float) -> Array[Vector3]:
	var at_end := smoothstep(size.y - .35, size.y, absf(z))
	var wheel_distance := absf(absf(z) - wheelbase / 2)
	var arch_radius := tire_radius + .052
	var lower := .18
	if wheel_distance <= arch_radius + .00001:
		lower = tire_radius + sqrt(maxf(0.0, arch_radius ** 2 - wheel_distance ** 2))
	var taper := .17 if id == "light-roadster" else .085
	var width := size.x - taper * at_end + .033 * (1.0 - smoothstep(.0, .44, wheel_distance))
	var end_height := deck.z if z >= 0 else deck.x
	var end_start := glass.w if z >= 0 else -glass.x
	var upper := lerpf(deck.y, end_height, smoothstep(end_start, size.y, absf(z)))
	var edge := minf(upper - .018, lower + .037)
	var top_x := 0.0
	if id == "light-roadster" and z >= glass.x and z <= glass.w:
		top_x = .59
	return [
		Vector3(side * (width - .10), minf(lower, upper - .032), z),
		Vector3(side * width, edge, z),
		Vector3(side * width, upper - .060, z),
		Vector3(side * (width - .084), upper, z),
		Vector3(side * maxf(top_x, .13), upper + .008, z),
		Vector3(side * top_x, upper + .008, z),
	]

func _door(side: float) -> void:
	var doors := 2 if id in ["rally-sedan", "sport-sedan", "luxury-muscle"] else 1
	for i in doors:
		var z := glass.w - .22 - float(i) * .82
		var handle_x := side * (size.x + .005)
		_box(Vector3(handle_x, deck.y - .10, z - .61), Vector3(.024, .042, .14), TRIM)
		_box(Vector3(handle_x, deck.y - .26, z), Vector3(.012, .36, .016), TRIM)
	_box(Vector3(side * (size.x - .030), .205, -.07), Vector3(.100, .087, 1.23), TRIM)
	_box(Vector3(side * (size.x + .035), deck.y + .10, glass.w - .11),
			Vector3(.17, .10, .15), paint)

func _hardtop(side: float) -> void:
	var rear := Vector3(side * (size.x - .094), deck.y, glass.x)
	var rear_roof := Vector3(side * (size.x - .233), roof, glass.y)
	var front_roof := Vector3(rear_roof.x, roof, glass.z)
	var front := Vector3(rear.x, deck.y, glass.w)
	_quad(rear, rear_roof, front_roof, front, paint, Vector3(side, .4, 0))
	_quad(rear_roof, front_roof, Vector3(0, roof, glass.z), Vector3(0, roof, glass.y),
			paint, Vector3.UP)
	var pane_low := rear.lerp(front, .09).lerp(rear_roof.lerp(front_roof, .09), .08)
	var pane_high := rear.lerp(front, .09).lerp(rear_roof.lerp(front_roof, .09), .92)
	var pane_top := rear.lerp(front, .92).lerp(rear_roof.lerp(front_roof, .92), .92)
	var pane_base := rear.lerp(front, .92).lerp(rear_roof.lerp(front_roof, .92), .08)
	var nudge := Vector3(side * .008, 0, 0)
	_quad(pane_low + nudge, pane_high + nudge, pane_top + nudge, pane_base + nudge, GLASS,
			Vector3(side, .3, 0))
	var pillar_bottom := pane_low.lerp(pane_base, .49)
	var pillar_top := pane_high.lerp(pane_top, .49)
	_quad(pillar_bottom + nudge * 2, pillar_top + nudge * 2,
			pillar_top + nudge * 2 + Vector3.BACK * .055,
			pillar_bottom + nudge * 2 + Vector3.BACK * .055, TRIM, Vector3.RIGHT * side)
	_windshield(rear, rear_roof, -1.0)
	_windshield(front, front_roof, 1.0)

func _windshield(low: Vector3, high: Vector3, direction: float) -> void:
	var normal := Vector3(0, .75, direction)
	_quad(low, high, Vector3(0, high.y, high.z), Vector3(0, low.y, low.z), TRIM, normal)
	var a := low.lerp(high, .11) * Vector3(.94, 1, 1) + normal * .005
	var b := low.lerp(high, .91) * Vector3(.94, 1, 1) + normal * .005
	_quad(a, b, Vector3(0, b.y, b.z), Vector3(0, a.y, a.z), GLASS, normal)

func _open_cockpit(side: float) -> void:
	var low := Vector3(side * .64, deck.y + .012, glass.w)
	var high := Vector3(side * .55, roof, glass.z)
	_windshield(low, high, 1.0)
	_box(Vector3(side * .30, .69, -.40), Vector3(.34, .44, .17), TRIM)
	_box(Vector3(side * .30, .49, -.25), Vector3(.37, .17, .42), TRIM)

func _fascia(direction: float) -> void:
	var front := direction > 0
	var z := direction * size.y
	var end := _profile(z, 1)
	for i in range(1, end.size() - 1):
		_quad(end[i], end[i + 1], end[i + 1] * Vector3(-1, 1, 1),
				end[i] * Vector3(-1, 1, 1), paint, Vector3.BACK * direction)
	var upper := deck.z if front else deck.x
	var face_y := upper - .135
	if front and id == "light-roadster":
		_lamp(0, .35, z + .032, .082, TRIM, direction, 4.4)
	elif front and id == "rally-sedan":
		_box(Vector3(0, .46, z + .033), Vector3(.60, .092, .075), TRIM)
		_box(Vector3(0, .32, z + .027), Vector3(.91, .132, .085), TRIM)
	else:
		_box(Vector3(0, face_y, z + direction * .012),
				Vector3(size.x * 1.58, .15, .065), TRIM)
	var lip := SILVER.darkened(.35) if id in ["classic-pony", "supercharged-muscle"] else TRIM
	_box(Vector3(0, .245, z), Vector3(size.x * 1.55, .059, .15), lip)
	for side in [-1, 1]:
		var light := CREAM if front else TAIL_RED
		var x: float = side * (size.x - .25)
		var face := z + direction * .055
		if id == "supercharged-muscle" and front:
			_lamp(x, face_y, face, .073, light, direction)
			_lamp(x - side * .165, face_y, face, .061, light, direction)
		elif id == "light-roadster":
			_lamp(x, face_y, face, .045 if front else .066, light, direction, 1.65)
		elif id == "rally-sedan" and front:
			_box(Vector3(x, face_y, face), Vector3(.28, .13, .044), GLASS)
			_lamp(x - side * .063, face_y, face + .027, .050, light, direction)
			_lamp(x + side * .061, face_y, face + .027, .041, light, direction)
		else:
			_box(Vector3(x, face_y, face), Vector3(.30, .093, .035), light)
		if not front:
			_lamp(side * .54, .222, face + .012 * direction, .049, SILVER, direction)
		if id == "rally-sedan" and front:
			_lamp(side * .56, .322, face, .064, CREAM, direction)
	if not front:
		_box(Vector3(0, face_y, z - .067), Vector3(.28, .089, .03), SILVER)

func _lamp(x: float, y: float, z: float, radius: float, color: Color, direction: float, aspect := 1.0) -> void:
	var center := Vector3(x, y, z)
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		_quad(center, center + Vector3(aspect * cos(a), sin(a), 0) * radius,
				center + Vector3(aspect * cos(b), sin(b), 0) * radius, center, color, Vector3.BACK * direction)

func _details() -> void:
	_box(Vector3(0, .32, 0), Vector3(size.x * 1.31, .29, size.y * 1.82), TRIM)
	match id:
		"rally-sedan":
			for side in [-1, 1]:
				_box(Vector3(side * .61, .96, -1.91), Vector3(.105, .31, .19), paint)
			_box(Vector3(0, 1.105, -1.91), Vector3(1.46, .073, .25), paint)
			_box(Vector3(0, .87, 1.37), Vector3(.46, .12, .32), paint)
			_box(Vector3(0, .892, 1.54), Vector3(.34, .062, .035), TRIM)
		"supercharged-muscle":
			_box(Vector3(0, .96, 1.15), Vector3(.46, .26, .61), Color("a9a3a2"))
			_box(Vector3(0, 1.105, 1.22), Vector3(.43, .14, .48), TRIM)
			for x in [-.133, 0, .133]:
				_lamp(x, 1.105, 1.468, .056, CREAM, 1)
				_lamp(x, 1.105, 1.478, .040, TRIM, 1)
			for stripe in [-.075, .075]:
				_box(Vector3(stripe, roof + .004, (glass.y + glass.z) * .5),
						Vector3(.109, .007, glass.z - glass.y), CREAM)
		"light-roadster", "v8-sports":
			for side in [-1, 1]:
				_box(Vector3(side * .53, deck.z + .072, size.y - .27),
						Vector3(.29, .022, .24), paint.darkened(.19))
		"rear-engine-sports":
			_box(Vector3(0, deck.x + .057, -1.95), Vector3(.98, .073, .21), TRIM)
