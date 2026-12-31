extends SceneTree

const Feedback := preload("res://scripts/traction_feedback.gd")
const Chassis := preload("res://scripts/chassis.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	var wheels: Array[Chassis.Wheel] = []
	for i in 4:
		var w := Chassis.Wheel.new()
		w.contact = true
		w.load_n = 3000
		w.velocity = Vector2(20, 4)
		w.tire.surface = "asphalt"
		w.tire.force.y = -2800
		w.tire.utilization = .85
		w.tire.angle_deg = 6
		wheels.append(w)
	var f := Feedback.new()
	for i in 60: f.step(wheels, 1.0 / 120)
	check(f.scrub > .3 and f.squeal < .1 and f.smoke == 0, "loaded state")
	for w in wheels:
		w.tire.utilization = .98
		w.tire.angle_deg = 9
	for i in 60: f.step(wheels, 1.0 / 120)
	check(f.squeal > .2 and f.smoke == 0 and f.low_motor > 0, "limit state")
	for w in wheels:
		w.tire.angle_deg = 20
	for i in 60: f.step(wheels, 1.0 / 120)
	check(f.smoke > .4 and f.squeal > .8 and f.low_motor <= .2801 and f.high_motor <= .1001, "slide state")
	for w in wheels:
		w.tire.angle_deg = 2
		w.tire.utilization = .4
	for i in 36: f.step(wheels, 1.0 / 120)
	check(f.squeal < .15 and f.smoke < .15 and f.low_motor < .04, "recovery release")
	for w in wheels:
		w.tire.angle_deg = 25
		w.tire.surface = "gravel"
	for i in 30: f.step(wheels, 1.0 / 120)
	check(f.smoke < .05, "loose surface has no asphalt smoke")
	check(f.crunch > 0, "gravel contact raises crunch feedback")
	print("Traction feedback failures: ", failures)
	quit(failures)
