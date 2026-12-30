extends RigidBody3D

# Local origin is the center of mass. Wheel order FL, FR, RL, RR.
const Coupe := preload("res://scripts/coupe.gd")
const G := 9.81
@export var front_share := 0.57
@export var com_height := 0.5
@export var frequency_hz := Vector2(1.9, 2.0)
@export var damping_ratio := Vector2(0.65, 0.70)
@export var bump_travel := 0.095
@export var pitch_compliance := 0.43

class Wheel:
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

var wheels: Array[Wheel] = []
var model := Coupe.new()

func _ready() -> void:
	mass = 1325.0
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3.ZERO
	inertia = Vector3(2050, 2250, 600)
	can_sleep = false
	linear_damp_mode = DAMP_MODE_REPLACE
	angular_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0
	angular_damp = 0
	collision_layer = 2
	var midpoint := Coupe.BASE * (front_share - 0.5)
	var hull := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.65, 0.75, 3.95)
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
		w.mount = Vector3(Coupe.TRACK * (-0.5 if i%2 == 0 else 0.5), 0,
				midpoint + Coupe.BASE * (axle - 0.5))
		w.spring = corner_mass * omega * omega
		w.damper = 2 * damping_ratio[axle] * corner_mass * omega
		w.sag = corner_mass * G / w.spring
		w.ray = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.DOWN, 1, [get_rid()])
		wheels.append(w)

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var pose := state.transform
	var up := pose.basis.y
	var space := state.get_space_state()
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
	for i in 4:
		var w := wheels[i]
		if w.contact:
			w.load_n = maxf(0, w.load_n + (-coupling if i < 2 else coupling))
			state.apply_force(w.normal * w.load_n, w.point - pose.origin)
		model.hubs[3-i].position.y = Coupe.R + w.compression - w.sag
	model.animate_wheels(-state.linear_velocity.dot(pose.basis.z) * state.step, 0)
