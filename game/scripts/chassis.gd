extends RigidBody3D

# Local origin is the center of mass. Wheel order FL, FR, RL, RR.
const Coupe := preload("res://scripts/coupe.gd")
const G := 9.81
const Catalog := preload("res://scripts/car_catalog.gd")
const ArchetypeModel := preload("res://scripts/archetype_model.gd")
@export var car_id := Catalog.DEFAULT
@export var front_share := 0.57
@export var com_height := 0.5
@export var frequency_hz := Vector2(1.9, 2.0)
@export var damping_ratio := Vector2(0.65, 0.70)
@export var bump_travel := 0.095
@export var pitch_compliance := 0.43

const Tire := preload("res://scripts/tire.gd")
const Steering := preload("res://scripts/steering.gd")
@export var tires_enabled := true
@export_range(.03,.08,.001) var relaxation_s := .05
@export_range(.1,2,.01) var peak_mu := 1.10
@export_range(.5,1,.01) var load_exponent := .92
@export_range(.5,4,.1) var wheel_inertia := 1.3
const Controls := preload("res://scripts/controls.gd")
const Powertrain := preload("res://scripts/powertrain.gd")
@export var powertrain := Powertrain.new()
@export var drag_n_per_mps2 := .56
@export var rolling_coefficient := .012
@export_range(0, 5, 0.05) var downforce_n_per_mps2 := 1.1
var controls := Controls.new()
var steering := Steering.new()
var steer_request := 0.0
var keyboard_request := true
var sideslip_deg := 0.0
var reset_pending := false
const CELL := 32.0
var segments := {}
var half_width := 3.5

class Wheel:
	var tire := Tire.new()
	var surface := "air"
	var velocity := Vector2.ZERO
	var drive_direction := 0.0
	var mount: Vector3
	var contact := false
	var point := Vector3.ZERO
	var normal := Vector3.ZERO
	var compression := 0.0
	var compression_speed := 0.0
	var load_n := 0.0
	var spring: float
	var damper: float
	var sag: float
	var ray: PhysicsRayQueryParameters3D

	func on_pavement() -> bool:
		return contact and load_n > 0 and tire.surface in ["asphalt", "worn", "paint"]

	func powered_slip() -> float:
		if not on_pavement() or drive_direction * tire.omega <= 0:
			return 0.0
		return maxf(0, tire.ratio * drive_direction)

var wheels: Array[Wheel] = []
var model: Coupe
var tire_radius := Coupe.R
var wheelbase := Coupe.BASE
var track := Coupe.TRACK
var launch_grip := 0.0

static func model_for(id: String) -> Coupe:
	if id == Catalog.DEFAULT or id not in Catalog.SPECS:
		return Coupe.new()
	return ArchetypeModel.new(id, Catalog.spec(id))

func _ready() -> void:
	mass = 1325.0
	inertia = Vector3(2050, 2230, 600)
	if car_id != Catalog.DEFAULT and car_id in Catalog.SPECS:
		_apply_archetype(Catalog.spec(car_id))
	if model == null:
		model = model_for(car_id)
	powertrain.reset(-linear_velocity.dot(basis.z) / tire_radius)
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3.ZERO
	can_sleep = false
	linear_damp_mode = DAMP_MODE_REPLACE
	angular_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0
	angular_damp = 0
	collision_layer = 2
	var midpoint := wheelbase * (front_share - 0.5)
	var hull := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.65 * track / Coupe.TRACK, .75, 3.95 * wheelbase / Coupe.BASE)
	hull.shape = box
	hull.position = Vector3(0, 0.06, midpoint)
	add_child(hull)
	model.name = "car_mesh"
	model.rotation.y = PI
	model.position = Vector3(0, -com_height, midpoint)
	add_child(model)
	for i in 4:
		var axle := 0 if i < 2 else 1
		var corner_mass := mass * (front_share if axle == 0 else 1.0 - front_share) / 2
		var omega := TAU * frequency_hz[axle]
		var w := Wheel.new()
		w.tire.reference_load = mass * G / 4
		w.tire.relaxation = relaxation_s
		w.tire.mu = peak_mu
		w.tire.exponent = load_exponent
		w.tire.inertia = wheel_inertia
		w.tire.radius = tire_radius
		w.tire.omega = -linear_velocity.dot(basis.z) / tire_radius
		w.mount = Vector3(track * (-0.5 if i%2 == 0 else 0.5), 0,
				midpoint + wheelbase * (axle - 0.5))
		w.spring = corner_mass * omega * omega
		w.damper = 2 * damping_ratio[axle] * corner_mass * omega
		w.sag = corner_mass * G / w.spring
		w.ray = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.DOWN, 1, [get_rid()])
		wheels.append(w)

func _apply_archetype(spec: Dictionary) -> void:
	mass = spec.mass
	front_share = spec.front_weight
	com_height = spec.com_height
	frequency_hz = spec.spring_hz
	launch_grip = spec.get("launch_grip", 0.0)
	peak_mu = spec.grip
	downforce_n_per_mps2 = spec.downforce
	drag_n_per_mps2 = spec.drag
	wheelbase = spec.wheelbase
	tire_radius = spec.radius
	track = spec.track
	wheel_inertia *= tire_radius ** 2 / Coupe.R ** 2
	var size_ratio := wheelbase / Coupe.BASE
	inertia *= (mass / 1325.0) * size_ratio ** 2 * float(spec.inertia_scale)
	powertrain.tire_radius = tire_radius
	powertrain.front_share = spec.front_drive
	powertrain.turbo_share = spec.get("turbo", 0.0)
	powertrain.ratios = PackedFloat32Array(spec.gears)
	powertrain.final_drive = spec.final_drive
	powertrain.launch_clutch_s = spec.clutch
	powertrain.full_throttle_launch_rpm = spec.launch_rpm
	powertrain.service_nm *= mass / 1325.0
	powertrain.brake_bias = lerpf(front_share, .75, .42)
	var engine: Array = spec.engine
	var torque: float = engine[0]
	var torque_rpm: float = engine[1]
	var power_rpm: float = engine[2]
	var power_torque := float(spec.kw) * 1000.0 * Powertrain.RPM_PER_RAD / power_rpm
	powertrain.redline = engine[3]
	powertrain.curve = [
		Vector2(1000, torque * float(spec.get("low_end", .60))),
		Vector2(lerpf(1000, torque_rpm, .64), torque * float(spec.get("low_end", .60) + .20)),
		Vector2(torque_rpm, torque),
		Vector2(power_rpm, power_torque),
		Vector2(powertrain.redline, power_torque * .86),
	]

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	# Discard the last pre-reset contact impulse still queued by the physics server.
	if reset_pending:
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		reset_pending = false
	var pose := state.transform
	var local := pose.basis.transposed() * state.linear_velocity
	sideslip_deg = rad_to_deg(atan2(local.x, maxf(absf(local.z),1.5)))
	var steer := steering.step(steer_request, keyboard_request, Vector2(local.x,local.z).length(),
			sideslip_deg, state.angular_velocity.dot(pose.basis.y), state.step)
	var up := pose.basis.y
	var speed := Vector2(local.x, local.z).length()
	# Feed the high-speed load through the suspension and leave low-speed grip
	# to the tires. The force ramps in continuously above 21 m/s.
	state.apply_central_force(-up * downforce_n_per_mps2 * speed * maxf(0.0, speed - 21.0))
	var space := state.get_space_state()
	if tires_enabled:
		var speeds := Vector4(wheels[0].tire.omega, wheels[1].tire.omega,
				wheels[2].tire.omega, wheels[3].tire.omega)
		powertrain.step(controls, speeds, state.step, -local.z / tire_radius)
		var planar := state.linear_velocity.slide(Vector3.UP)
		state.apply_central_force(-planar * planar.length() * drag_n_per_mps2)
	var pitch_delta := 0.0
	var supported := true
	for w in wheels:
		w.ray.from = pose * w.mount
		w.ray.to = w.ray.from - up * (com_height + w.sag)
		var hit := space.intersect_ray(w.ray)
		w.contact = not hit.is_empty() and up.dot(hit.normal) > 0.25
		w.load_n = 0
		w.compression = 0
		w.compression_speed = 0
		w.normal = Vector3.ZERO
		w.point = w.ray.to
		if not w.contact:
			supported = false
			continue
		w.point = hit.position
		if tires_enabled:
			w.surface = surface_at(hit.collider, w.point)
		w.normal = hit.normal
		w.compression = (w.point - w.ray.to).dot(up)
		var velocity := state.linear_velocity + state.angular_velocity.cross(w.point - pose.origin)
		w.compression_speed = -velocity.dot(w.normal) / up.dot(w.normal)
		w.load_n = w.spring * w.compression + w.damper * w.compression_speed
		w.load_n += 4 * w.spring * maxf(0, w.compression - w.sag - bump_travel)
		pitch_delta += signf(-w.mount.z) * (w.compression - w.sag) * 0.5

	# Soften only the pitch mode. Equal and opposite spring corrections
	# preserve heave and roll and never inject an acceleration-based load.
	var kf := wheels[0].spring
	var kr := wheels[2].spring
	var coupling := pitch_compliance * kf * kr / (kf + kr) * pitch_delta if supported else 0.0
	var drive_direction := signf(controls.drive()) if controls.brake == 0 else 0.0
	for i in 4:
		var w := wheels[i]
		if w.contact:
			w.load_n = maxf(0, w.load_n + (-coupling if i < 2 else coupling))
			state.apply_force(w.normal * w.load_n, w.point - pose.origin)
		var hub := model.hubs[3-i]
		hub.position.y = tire_radius + w.compression - w.sag
		hub.rotation.y = steer if i < 2 else 0.0
		if tires_enabled:
			var driven := powertrain.front_share > 0 if i < 2 else powertrain.front_share < 1
			# Keep identifying powered overspeed while the rev limiter cuts torque.
			w.drive_direction = drive_direction if driven else 0.0
			w.tire.drive_nm = powertrain.drive_nm[i]
			# Limit launch torque against the load and lateral work at each
			# contact. Fade the limit out before the normal cornering range.
			if launch_grip > 0 and drive_direction > 0 and not controls.handbrake and w.load_n > 0:
				var remaining := sqrt(maxf(0, 1.0 - w.tire.filtered.y ** 2))
				var slip_limit := lerpf(1.0, .36, smoothstep(.09, .26, w.tire.ratio))
				var ceiling := w.tire.capacity(w.load_n, w.surface) * tire_radius * remaining * launch_grip * slip_limit
				var blend := 1.0 - smoothstep(19.0, 28.0, speed)
				w.tire.drive_nm = lerpf(w.tire.drive_nm, minf(w.tire.drive_nm, ceiling), blend)
			var rolling := rolling_coefficient + float(Tire.EXTRA_ROLLING.get(w.surface, 0.0))
			w.tire.brake_nm = powertrain.brake_nm[i] + rolling * w.load_n * tire_radius
			var service_only := controls.brake > 0 and not (i >= 2 and controls.handbrake)
			w.tire.abs_slip = powertrain.abs_slip if powertrain.abs_enabled and service_only else 0.0
			_apply_tire(state, w, hub.rotation.y)
			hub.get_child(0).rotation.x = w.tire.spin

func _apply_tire(state: PhysicsDirectBodyState3D, w: Wheel, angle: float) -> void:
	if w.load_n <= 0:
		w.velocity = Vector2.ZERO
		w.tire.step(w.velocity,0,"air",state.step)
		return
	var pose := state.transform
	var arm := w.point - pose.origin
	var velocity := state.linear_velocity + state.angular_velocity.cross(arm)
	var direction := (-pose.basis.z).rotated(pose.basis.y, angle)
	var forward := direction.slide(w.normal).normalized()
	var right := forward.cross(w.normal)
	w.velocity = Vector2(velocity.dot(forward),velocity.dot(right))
	w.tire.step(w.velocity,w.load_n,w.surface,state.step)
	state.apply_force(forward*w.tire.force.x + right*w.tire.force.y,arm)

# Index only segments within reach of each cell, once at handoff.
func set_route(route: Array[Vector3], width: float) -> void:
	half_width = width
	segments.clear()
	for i in range(1,route.size()):
		var a := Vector2(route[i-1].x,route[i-1].z)
		var b := Vector2(route[i].x,route[i].z)
		var bounds := Rect2(a,b-a).abs().grow(half_width + 1.0)
		var low := Vector2i((bounds.position/CELL).floor())
		var high := Vector2i((bounds.end/CELL).floor())
		for x in range(low.x,high.x+1):
			for y in range(low.y,high.y+1):
				var cell := Vector2i(x,y)
				if not segments.has(cell):
					segments[cell] = []
				segments[cell].append([a,b])

func surface_at(collider: Object, point: Vector3) -> String:
	var material := String(collider.get_meta("surface","asphalt"))
	if segments.is_empty() or material not in ["asphalt","grass"]:
		return material
	var p := Vector2(point.x,point.z)
	var nearest := INF
	for edge in segments.get(Vector2i((p/CELL).floor()),[]):
		var closest := Geometry2D.get_closest_point_to_segment(p,edge[0],edge[1])
		nearest = minf(nearest,p.distance_squared_to(closest))
	var distance := sqrt(nearest)
	if material == "grass":
		return "gravel" if distance < half_width + 1.25 else "grass"
	# Same normalized stripe widths as road_asphalt.gdshader.
	var d := distance/(2*half_width)
	return "paint" if absf(d-.466)<.009 or absf(d-.018)<.008 else "asphalt"

func spin_pulse() -> void:
	for w in wheels:
		w.tire.omega += 12.0/tire_radius

func abs_active() -> bool:
	for w in wheels:
		if w.tire.abs_active:
			return true
	return false

func reset_motion() -> void:
	reset_pending = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	powertrain.reset(0)
	controls = Controls.new()
	steering = Steering.new()
	for w in wheels:
		w.drive_direction = 0
		w.tire.drive_nm = 0
		w.tire.brake_nm = 0
		w.tire.abs_slip = 0
		w.tire.omega = 0
		w.tire.spin = 0
		w.tire.step(Vector2.ZERO,0,"air",0)
