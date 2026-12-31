extends RefCounted

# Presentation state derived from the simulation. It never feeds tire forces.
const ContactFX := preload("res://scripts/contact_fx.gd")

var scrub := 0.0
var squeal := 0.0
var smoke := 0.0
var crunch := 0.0
var low_motor := 0.0
var high_motor := 0.0
var side_bias := 0.0
var peak_hold := 0.0
var peak_timer := 0.0

func step(wheels: Array, dt: float) -> void:
	var driven_use := 0.0
	var rear_angle := 0.0
	var signed_rear := 0.0
	var valid_slide := false
	var powered_screech := 0.0
	var lateral_screech := 0.0
	for i in wheels.size():
		var w = wheels[i]
		var slip: float = w.powered_slip()
		powered_screech = maxf(powered_screech, smoothstep(.12, .55, slip)
				* smoothstep(200.0, 3600.0, ContactFX.powered_work(w, slip)))
		if w.on_pavement():
			var angle: float = absf(w.tire.angle_deg)
			lateral_screech = maxf(lateral_screech, smoothstep(7.0, 11.0, angle)
					* smoothstep(300.0, 2400.0, ContactFX.lateral_work(w)))
		if i >= 2:
			driven_use = maxf(driven_use, w.tire.utilization)
			if absf(w.tire.angle_deg) > rear_angle:
				rear_angle = absf(w.tire.angle_deg)
				signed_rear = w.tire.angle_deg
			valid_slide = valid_slide or (w.contact and w.load_n > 0 and
					w.tire.surface in ["asphalt", "worn", "paint"] and absf(w.velocity.x) > 6.0)
	var gravel := 0.0
	for i in wheels.size():
		var w = wheels[i]
		if w.tire.surface == "gravel" and w.contact and w.load_n > 0:
			gravel = maxf(gravel, smoothstep(3.0, 15.0, absf(w.velocity.x)) * clampf(w.load_n / 4000.0, 0.0, 1.0))
	var load_warning := maxf(smoothstep(.70, 1.0, driven_use), smoothstep(4.0, 10.0, rear_angle))
	var slide := smoothstep(7.0, 11.0, rear_angle) * load_warning
	var smoke_target := smoothstep(10.0, 30.0, rear_angle) if valid_slide else 0.0
	# Attack quickly enough to warn; release over roughly 0.20 s without flicker.
	var attack := 1.0 - exp(-dt * 18.0)
	var release := 1.0 - exp(-dt * 9.0)
	scrub = lerpf(scrub, load_warning * (1.0 - .55 * slide), attack if load_warning > scrub else release)
	var squeal_target := maxf(lateral_screech, powered_screech)
	squeal = lerpf(squeal, squeal_target, attack if squeal_target > squeal else release)
	smoke = lerpf(smoke, smoke_target, attack if smoke_target > smoke else release)
	crunch = lerpf(crunch, gravel, attack if gravel > crunch else release)
	low_motor = lerpf(.08, .16, clampf((driven_use - .90) / .10, 0, 1)) * slide
	low_motor = maxf(low_motor, lerpf(.14, .28, smoke) * smoke)
	high_motor = lerpf(.04, .10, smoke) * smoke
	side_bias = signf(signed_rear) * smoke
	if driven_use >= peak_hold:
		peak_hold = driven_use
		peak_timer = .4
	else:
		peak_timer = maxf(0, peak_timer - dt)
		if peak_timer == 0:
			peak_hold = move_toward(peak_hold, driven_use, dt * 1.5)

func utilization_color(value: float) -> Color:
	if value >= .95:
		return Color("ef4b45")
	if value >= .70:
		return Color("f0a43a")
	return Color("55a9d6")
