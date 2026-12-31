extends RefCounted

# Presentation state derived from the simulation. It never feeds tire forces.
var scrub := 0.0
var squeal := 0.0
var smoke := 0.0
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
	var drive_slip := 0.0
	for i in wheels.size():
		var w = wheels[i]
		drive_slip = maxf(drive_slip, w.powered_slip())
		if i >= 2:
			driven_use = maxf(driven_use, w.tire.utilization)
			if absf(w.tire.angle_deg) > rear_angle:
				rear_angle = absf(w.tire.angle_deg)
				signed_rear = w.tire.angle_deg
			valid_slide = valid_slide or (w.contact and w.load_n > 0 and
					w.tire.surface in ["asphalt", "worn", "paint"] and absf(w.velocity.x) > 6.0)
	var load_warning := maxf(smoothstep(.70, 1.0, driven_use), smoothstep(4.0, 10.0, rear_angle))
	var slide := smoothstep(7.0, 11.0, rear_angle) * load_warning
	var smoke_target := smoothstep(10.0, 30.0, rear_angle) if valid_slide else 0.0
	# Attack quickly enough to warn; release over roughly 0.20 s without flicker.
	var attack := 1.0 - exp(-dt * 18.0)
	var release := 1.0 - exp(-dt * 9.0)
	scrub = lerpf(scrub, load_warning * (1.0 - .55 * slide), attack if load_warning > scrub else release)
	var squeal_target := maxf(slide, smoothstep(.12, .55, drive_slip))
	squeal = lerpf(squeal, squeal_target, attack if squeal_target > squeal else release)
	smoke = lerpf(smoke, smoke_target, attack if smoke_target > smoke else release)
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
