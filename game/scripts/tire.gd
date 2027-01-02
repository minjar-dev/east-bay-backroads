extends RefCounted

# Wheel coordinates are (forward, right). Positive spin rolls forward.
const LAT := [Vector2(0,0), Vector2(2,.40), Vector2(4,.72), Vector2(6,.93),
	Vector2(8,1), Vector2(10,.995), Vector2(15,.98), Vector2(20,.96),
	Vector2(30,.92), Vector2(45,.86), Vector2(60,.74), Vector2(90,.60)]
const LONG := [Vector2(0,0), Vector2(.03,.45), Vector2(.06,.76),
	Vector2(.10,.98), Vector2(.12,1), Vector2(.20,.95), Vector2(.40,.85),
	Vector2(.70,.76), Vector2(1,.70), Vector2(2,.60)]
const GRIP := {"asphalt":1.0, "worn":.95, "paint":.90, "gravel":.83, "dirt":.79, "grass":.75}
const EXTRA_ROLLING := {"gravel":.115, "dirt":.05, "grass":.13}
const R := preload("res://scripts/coupe.gd").R
const SUBSTEPS := 8
var reference_load := 3000.0
var inertia := 1.3
var radius := R
var relaxation := .05
var mu := 1.10
var exponent := .92
var drive_nm := 0.0
var brake_nm := 0.0
var abs_slip := 0.0
var abs_active := false
var omega := 0.0
var spin := 0.0
var ratio := 0.0
var angle_deg := 0.0
var utilization := 0.0
var surface := "air"
var force := Vector2.ZERO
var filtered := Vector2.ZERO

static func curve(points: Array, x: float) -> float:
	var prev: Vector2 = points[0]
	for p: Vector2 in points:
		if p.x > prev.x and x <= p.x:
			return lerpf(prev.y, p.y, inverse_lerp(prev.x, p.x, x))
		prev = p
	return prev.y

static func demand(slip: float, angle: float) -> Vector2:
	var fx := signf(slip) * curve(LONG,absf(slip))
	var fy := -signf(angle) * curve(LAT,absf(angle))
	# Both pure axes have the same peak coefficient in this spec.
	return Vector2(fx,fy).limit_length(1.0)

func capacity(load_n: float, material: String) -> float:
	return mu * float(GRIP.get(material,1.0)) * reference_load * pow(load_n/reference_load,exponent)

func step(speed: Vector2, load_n: float, material: String, dt: float) -> void:
	force = Vector2.ZERO
	utilization = 0
	abs_active = false
	surface = material
	if load_n <= 0:
		surface = "air"
		filtered = Vector2.ZERO
		angle_deg = 0
		ratio = 0
		omega = move_toward(omega + drive_nm*dt/inertia,0,brake_nm*dt/inertia)
		spin = fposmod(spin + omega*dt,TAU)
		return
	var peak := capacity(load_n, material)
	var h := dt/SUBSTEPS
	var blend := 1.0 - exp(-h/relaxation)
	# Regularize the slip equations at walking speed, including reverse.
	var denominator := maxf(absf(speed.x), 1.5)
	angle_deg = rad_to_deg(atan2(speed.y,denominator))
	# Resolve fast wheel spin within a chassis tick. Apply the same impulse
	# to the wheel and the body, with opposite reaction at the tread.
	var brake_step := brake_nm * h / inertia
	var use_abs := abs_slip > 0 and absf(speed.x) > 1.5
	var threshold := absf(speed.x) * (1-abs_slip) / radius
	for i in SUBSTEPS:
		ratio = (omega*radius-speed.x)/denominator
		filtered = filtered.lerp(demand(ratio,angle_deg),blend)
		var instant := filtered * peak
		omega += (drive_nm - instant.x * radius) * h / inertia
		# Release service pressure once the tread reaches the ABS threshold.
		# A locked wheel recovers only through the contact torque.
		var applied := brake_step
		if use_abs:
			applied = minf(brake_step, maxf(0, omega * signf(speed.x) - threshold))
			abs_active = abs_active or applied < brake_step
		omega = move_toward(omega,0,applied)
		spin = fposmod(spin + omega*h,TAU)
		force += instant/SUBSTEPS
	utilization = force.length()/peak
