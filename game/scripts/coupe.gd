extends Node3D

# +Z nose, origin directly between axles on the road plane.
const BASE := 2.52
const TRACK := 1.48
const R := 0.315
const PAINT := Color("#e04020")
const EDGE := Color("#ff7640")
const INK := Color("#191827")
const GLASS := Color("#324260")
const SKY := Color("#738fa8")
const SILVER := Color("#d9d7c9")
const RUBBER := Color("#292735")
const CEL := preload("res://scripts/coupe.gdshader")

var last_light := false:
	set(value):
		last_light = value
		if is_node_ready():
			_material.set_shader_parameter("last_light", value)
var hubs: Array[Node3D] = []
var wheelbase := BASE
var track := TRACK
var tire_radius := R
var rim_color := SILVER
var hood_mount := Vector3(0.0, 1.04, 1.06)
var driver_mount := Vector3(0.33, 1.17, -0.34)
var _builder := SurfaceTool.new()
var _material := ShaderMaterial.new()
var _roll := 0.0

func _ready() -> void:
	_material.shader = CEL
	_material.set_shader_parameter("last_light", last_light)
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://assets/ink.gdshader")
	_material.next_pass = ink
	_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	_body()
	_mount(self, _builder.commit(), "Coachwork")
	_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	_wheel()
	var wheel := _builder.commit()
	for axle in [-1, 1]:
		for side in [-1, 1]:
			var hub := Node3D.new()
			hub.name = ("Front" if axle > 0 else "Rear") + ("Left" if side > 0 else "Right")
			hub.position = Vector3(side * track / 2, tire_radius, axle * wheelbase / 2)
			add_child(hub)
			hubs.append(hub)
			_mount(hub, wheel, "Wheel")
			var radial_scale := tire_radius / R
			hub.get_child(0).scale = Vector3(1.0, radial_scale, radial_scale)
	_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	_interior()
	_mount(self, _builder.commit(), "Interior")
	$Interior.layers = 4
	$Interior.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _mount(parent: Node3D, geometry: Mesh, label: String) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = geometry
	part.material_override = _material
	parent.add_child(part)

func animate_wheels(distance: float, steer: float) -> void:
	_roll = fposmod(_roll + distance/tire_radius, TAU)
	for hub in hubs:
		hub.rotation.y = steer if hub.position.z > 0 else 0.0
		hub.get_child(0).rotation.x = _roll

# Keep the controller and its chase pivot level. Wheels follow the road
# independently, while the body takes the mean axle and side slopes.
func fit_to_road(offset: float, sample_height: Callable) -> void:
	position.y = -offset
	var mean := 0.0
	var pitch := 0.0
	var bank := 0.0
	for hub in hubs:
		var p := hub.global_position
		var height := float(sample_height.call(p.x, p.z)) - global_position.y
		hub.position.y = height + tire_radius
		mean += height * 0.25
		pitch -= signf(hub.position.z) * height / (2.0 * wheelbase)
		bank += signf(hub.position.x) * height / (2.0 * track)
	$Coachwork.position.y = mean
	$Coachwork.rotation = Vector3(atan(pitch), 0.0, atan(bank))

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color,outward: Vector3) -> void:
	var n := (b-a).cross(d-a).normalized()
	if n.is_zero_approx():
		n = (c-b).cross(a-b).normalized()
	if n.dot(outward)<0:
		n = -n
	_builder.set_normal(n)
	_builder.set_color(color)
	for point in [a,b,c,a,c,d]:
		_builder.add_vertex(point)

func _box(center: Vector3,size: Vector3,color: Color) -> void:
	var axes := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
	for i in 3:
		var u: Vector3 = axes[(i+1)%3]*size/2
		var v: Vector3 = axes[(i+2)%3]*size/2
		for s in [-1,1]:
			var n: Vector3 = axes[i]*s
			var p := center+n*size/2
			_quad(p-u-v,p+u-v,p+u+v,p-u+v,color,n)

# Longitudinal stations cut the arch directly into the lower edge.
func _section(z: float,s: float) -> Array:
	var gap := absf(absf(z)-BASE/2)
	var arch := sqrt(maxf(0.0,0.365**2-gap**2))
	var bottom := R+arch if gap<=0.3651 else 0.15
	var end := maxf(absf(z)-1.83,0.0)
	var w := 0.858+0.036*maxf(0,1-gap/0.64)-0.31*end
	var h := 0.853-0.066*maxf(0,z-0.86)-0.21*end
	return [Vector3(s*(w-0.15),bottom,z),Vector3(s*(w-0.028),bottom,z),
		Vector3(s*w,bottom+0.035,z),Vector3(s*w,h-0.079,z),
		Vector3(s*(w-0.042),h-0.024,z),Vector3(s*(w-0.118),h,z),Vector3(0,h+0.017,z)]

func _body() -> void:
	var stations := [-2.12,-2.02,-1.83,-0.62,0.0,0.86,1.83,2.03,2.14]
	for axle in [-1,1]:
		for i in 17:
			stations.append(axle*BASE/2+0.365*cos(i*PI/16))
		for s in [-1,1]:
			stations.append(axle*BASE/2+s*0.367)
	stations.sort()
	for s in [-1,1]:
		var side: Vector3 = Vector3.RIGHT*s
		var prev := _section(stations[0],s)
		for z in stations.slice(1):
			var cur := _section(z,s)
			for i in 6:
				_quad(prev[i],prev[i+1],cur[i+1],cur[i],
					[INK,PAINT,PAINT,EDGE,PAINT,PAINT][i],side+Vector3.UP*(1 if i>=3 else 0))
			prev = cur
		_cabin(s)
		_box(Vector3(s*0.84,0.168,0),Vector3(0.092,0.09,1.78),INK)
		_box(Vector3(s*0.85,0.22,0),Vector3(0.074,0.033,1.78),EDGE)
		_box(Vector3(s*0.862,0.707,-0.47),Vector3(0.024,0.039,0.18),INK)
		_box(Vector3(s*0.86,0.897,0.58),Vector3(0.19,0.039,0.061),INK)
		_box(Vector3(s*0.965,0.94,0.575),Vector3(0.16,0.083,0.135),PAINT)
		_box(Vector3(s*0.965,0.94,0.506),Vector3(0.134,0.062,0.01),SKY)
		for z in [-0.71,0.74]:
			_box(Vector3(s*0.867,0.504,z),Vector3(0.009,0.53,0.012),INK)
	_box(Vector3(0,0.44,0),Vector3(1.29,0.55,3.95),INK)
	for z in [-2.12,2.14]:
		var f := signf(z)
		var section := _section(z,1)
		for i in range(1,6):
			var a: Vector3 = section[i]
			var b: Vector3 = section[i+1]
			_quad(a,b,b*Vector3(-1,1,1),a*Vector3(-1,1,1),PAINT,Vector3.BACK*f)
		_box(Vector3(0,0.169,z-f*0.045),Vector3(1.56,0.088,0.16),INK)
		_box(Vector3(0,0.59,z+f*0.008),Vector3(1.49,0.185,0.035),INK)
		for s in [-1,1]:
			for i in 3:
				_box(Vector3(s*(0.334+i*0.152),0.595,z+f*0.03),Vector3(0.131,0.112,0.02),
					Color("#fff4c5") if f>0 else Color("#ff2845"))
			_box(Vector3(s*0.64,0.354,z+f*0.01),Vector3(0.182,0.058,0.03),Color("#ffab39"))
	_box(Vector3(0,0.34,2.154),Vector3(0.86,0.152,0.03),INK)
	_box(Vector3(0,0.382,-2.143),Vector3(0.395,0.155,0.02),INK)
	_box(Vector3(0,0.382,-2.158),Vector3(0.34,0.12,0.015),SILVER)
	_box(Vector3(0,0.599,-2.16),Vector3(0.104,0.043,0.018),EDGE)
	_box(Vector3(0,0.842,-2.008),Vector3(1.61,0.082,0.159),PAINT)
	_box(Vector3(0,0.881,-2.008),Vector3(1.62,0.015,0.17),INK)
	for x in [-0.57,-0.43]:
		_box(Vector3(x,0.164,-2.203),Vector3(0.123,0.082,0.09),SILVER)
		_box(Vector3(x,0.164,-2.251),Vector3(0.1,0.06,0.01),INK)

func _cabin(s: float) -> void:
	var side: Vector3 = Vector3.RIGHT*s
	var a := Vector3(s*0.797,0.818,-1.51)
	var b := Vector3(s*0.616,1.302,-0.719)
	var c := Vector3(s*0.616,1.302,0.237)
	var d := Vector3(s*0.797,0.818,0.956)
	_quad(a,b,c,d,PAINT,side)
	_quad(b,c,Vector3(0,1.302,c.z),Vector3(0,1.302,b.z),PAINT,Vector3.UP)
	for pair in [[a,b],[d,c]]:
		var p: Vector3 = pair[0]
		var q: Vector3 = pair[1]
		var n := Vector3(0,1,signf(p.z))
		_quad(p,q,Vector3(0,1.302,q.z),Vector3(0,p.y,p.z),PAINT,n)
		var u := p.lerp(q,0.125)-side*0.066+n*0.007
		var v := p.lerp(q,0.923)-side*0.049+n*0.007
		_quad(u,v,Vector3(0,v.y,v.z),Vector3(0,u.y,u.z),GLASS,n)
		var t := u.lerp(v,0.79)+n*0.003
		_quad(t,v+n*0.003,Vector3(0,v.y,v.z)+n*0.003,Vector3(0,t.y,t.z),SKY,n)
	var l := Vector3(s*0.789,0.872,-1.188)
	var m := Vector3(s*0.649,1.252,-0.601)
	var o := Vector3(m.x,m.y,0.21)
	var p := Vector3(l.x,l.y,0.821)
	_quad(l,m,o,p,INK,side)
	for span in [[-1.105,-0.58,-0.435,-0.435],[-0.38,-0.38,0.19,0.757]]:
		var u := Vector3(s*0.785,0.894,span[0])
		var v := Vector3(s*0.662,1.225,span[1])
		var w := Vector3(v.x,v.y,span[2])
		var t := Vector3(u.x,u.y,span[3])
		_quad(u,v,w,t,GLASS,side)
		_quad(u.lerp(v,0.8)+side*0.002,v+side*0.002,w+side*0.002,t.lerp(w,0.8)+side*0.002,SKY,side)

func _radial(x: float,radius: float,angle: float) -> Vector3:
	return Vector3(x,radius*cos(angle),radius*sin(angle))

func _wheel() -> void:
	var rings := [[0,R],[0.084,R],[0.108,0.293],[0.11,0.223],[0.114,0.217],[0.114,0.197],[0.101,0.185],[0.101,0]]
	for s in [-1,1]:
		var side: Vector3 = Vector3.RIGHT*s
		for i in 48:
			var a := i*TAU/48
			var b := (i+1)*TAU/48
			for j in rings.size()-1:
				var start: Array = rings[j]
				var end: Array = rings[j+1]
				_quad(_radial(s*start[0],start[1],a),_radial(s*start[0],start[1],b),
					_radial(s*end[0],end[1],b),_radial(s*end[0],end[1],a),
					[INK,RUBBER,RUBBER,INK,rim_color,SKY,INK][j],side+_radial(0,1,a))
		for i in 5:
			var a := i*TAU/5
			_quad(_radial(s*0.113,0.036,a-0.7),_radial(s*0.113,0.036,a+0.7),
				_radial(s*0.113,0.199,a+0.24),_radial(s*0.113,0.199,a-0.09),rim_color,side)
		_box(side*0.114,Vector3(0.011,0.064,0.064),EDGE)

# Model coordinates face +Z; the left seat is on +X after the chassis rotates it.
func _interior() -> void:
	var dash_y := driver_mount.y - .29
	var dash_z := driver_mount.z + .61
	_box(Vector3(0, dash_y, dash_z), Vector3(track * .89, .18, .34), Color("302739"))
	_box(Vector3(driver_mount.x, dash_y + .09, dash_z - .09),
			Vector3(.33, .12, .13), INK)
	_box(Vector3(0, dash_y - .2, dash_z - .38), Vector3(.20, .22, .76), INK)
	var wheel := driver_mount + Vector3(0, -.22, .43)
	for i in 16:
		var angle := TAU * i / 16
		var a := Vector3(cos(angle), sin(angle), 0)
		var b := Vector3(cos(angle + TAU / 16), sin(angle + TAU / 16), 0)
		_quad(wheel + a * .133, wheel + a * .158, wheel + b * .158,
				wheel + b * .133, RUBBER, Vector3.FORWARD)
	_box(wheel, Vector3(.26, .027, .045), SILVER)
	_box(wheel, Vector3(.072, .065, .055), INK)
