extends Resource

# One instance per chassis. All torques at the tire boundary are wheel Nm.
const Controls := preload("res://scripts/controls.gd")
const Tire := preload("res://scripts/tire.gd")
const RPM_PER_RAD := 60.0 / TAU

@export_group("Engine")
@export var curve: Array[Vector2] = [
	Vector2(1000,140), Vector2(2000,230), Vector2(3000,370), Vector2(4000,508),
	Vector2(4500,508), Vector2(5000,500), Vector2(5500,465), Vector2(6000,427),
	Vector2(6500,390), Vector2(7000,350), Vector2(7200,325)]
@export var idle := 900.0
@export var redline := 7200.0
@export var launch_rpm := 1400.0
@export var full_throttle_launch_rpm := 3500.0
@export var launch_fade_mps := Vector2(3.0, 9.0)
@export var clutch_s := .55
@export var launch_clutch_s := 1.12
@export var boost_range := Vector2(2800,3800)
@export_range(.25,.45,.01) var spool_s := .32
@export_range(0,1) var turbo_share := .32
@export var overrun_nm := 25.0
@export var tire_radius := Tire.R

@export_group("Gearbox")
@export var ratios := PackedFloat32Array([3.17,1.89,1.30,.97,.74])
@export var final_drive := 4.11
@export var efficiency := .85
@export var shift_s := .18
@export var automatic := true

@export_group("Differentials")
@export_range(0,1) var front_share := .40
@export var front_lock := Vector2(.20,.10)
@export var rear_lock := Vector2(.45,.20)
@export var center_lock := .30

@export_group("Brakes")
@export var service_nm := 5500.0
@export var brake_bias := .65
@export var handbrake_nm := 2200.0
@export var abs_enabled := true
@export_range(.10,.15,.01) var abs_slip := .12

var gear := 1
var rpm := idle
var boost := 0.0
var drive_nm := Vector4.ZERO
var brake_nm := Vector4.ZERO
var shift_left := 0.0
var clutch := 0.0
var _omega := 0.0

func full_torque(at_rpm: float) -> float:
	return Tire.curve(curve, maxf(at_rpm, curve[0].x))

func shaft_rpm(omega: float, selected: int) -> float:
	return absf(omega) * ratios[selected-1] * final_drive * RPM_PER_RAD

func reset(omega: float) -> void:
	_omega = omega
	gear = 1
	while gear < ratios.size() and shaft_rpm(omega, gear) > redline * .92:
		gear += 1
	rpm = clampf(shaft_rpm(omega, gear), idle, redline)
	clutch = 1.0 if rpm > idle else 0.0
	boost = 0
	shift_left = 0
	drive_nm = Vector4.ZERO
	brake_nm = Vector4.ZERO

func shift(direction: int) -> void:
	var next := gear + direction
	if shift_left > 0 or next < 1 or next > ratios.size():
		return
	if direction < 0 and shaft_rpm(_omega, next) >= redline:
		return
	gear = next
	shift_left = shift_s

# Lock is the maximum torque difference as a fraction of axle torque.
# Ramp it in over 10% relative speed difference, with a low-speed floor.
func _bias(left: float, right: float, lock: float) -> float:
	var scale := maxf(10, .5 * (absf(left) + absf(right)))
	return .5 * lock * clampf((right-left) / (.10*scale), -1, 1)

func _split(total: float, wheels: Vector4) -> Vector4:
	var front := .5 * (wheels.x + wheels.y)
	var rear := .5 * (wheels.z + wheels.w)
	var f := total * front_share
	if front_share > 0 and front_share < 1:
		f += absf(total) * _bias(front, rear, center_lock)
	var r := total - f
	var coast := int(total * (front + rear) < 0)
	var fl := f * .5 + absf(f) * _bias(wheels.x, wheels.y, front_lock[coast])
	var rl := r * .5 + absf(r) * _bias(wheels.z, wheels.w, rear_lock[coast])
	return Vector4(fl, f-fl, rl, r-rl)

func step(c: Controls, wheels: Vector4, dt: float, road_omega: float) -> void:
	_brake(c)
	drive_nm = Vector4.ZERO
	var throttle := absf(c.drive()) if c.brake == 0 else 0.0
	var front := .5 * (wheels.x + wheels.y)
	var rear := .5 * (wheels.z + wheels.w)
	if front_share <= 0:
		_omega = rear
	elif front_share >= 1:
		_omega = front
	else:
		_omega = .5 * (front + rear)
	_select_gear(c.reverse, throttle, road_omega)
	var coupled := shaft_rpm(_omega,gear)
	var target := clampf(coupled, idle, redline)
	if shift_left > 0:
		rpm = lerpf(rpm, target, minf(dt/shift_left,1))
		shift_left = maxf(0, shift_left-dt)
		return
	var takeoff := 0.0
	if gear == 1 and not c.reverse:
		takeoff = 1.0 - smoothstep(launch_fade_mps.x, launch_fade_mps.y, absf(road_omega) * tire_radius)
	var crank := _engine(throttle, coupled, target, dt, takeoff)
	if c.brake > 0 or (coupled >= redline and throttle > 0):
		return
	if c.reverse:
		crank = -crank
	elif _omega > 0:
		crank -= overrun_nm * (1-throttle) * inverse_lerp(idle,redline,rpm)
	drive_nm = _split(crank * ratios[gear-1] * final_drive * efficiency, wheels)

func _brake(c: Controls) -> void:
	var front := c.brake * service_nm * brake_bias * .5
	var rear := c.brake * service_nm * (1-brake_bias) * .5
	if c.handbrake:
		rear = maxf(rear, handbrake_nm)
	brake_nm = Vector4(front,front,rear,rear)

func _select_gear(reverse: bool, throttle: float, road_omega: float) -> void:
	if reverse:
		gear = 1
		shift_left = 0
	elif automatic and shift_left <= 0:
		# Wheelspin alone must not trigger an upshift.
		if shaft_rpm(road_omega,gear) >= redline - 600 and throttle > 0:
			shift(1)
		elif gear > 1 and shaft_rpm(road_omega,gear) < minf(3000.0, redline * .45):
			shift(-1)

func _engine(throttle: float, coupled: float, target: float, dt: float, takeoff: float) -> float:
	# Automatic clutch slips at launch and disengages near rest on lift.
	var launch_ceiling := lerpf(launch_rpm, full_throttle_launch_rpm, takeoff)
	rpm = maxf(target, lerpf(idle, launch_ceiling, throttle)) if gear == 1 else target
	if coupled >= launch_rpm:
		clutch = 1.0
	else:
		var engagement_s := lerpf(clutch_s, launch_clutch_s, takeoff) if throttle > 0 else clutch_s
		clutch = move_toward(clutch, 1.0 if throttle > 0 else 0.0, dt / engagement_s)
	var available := smoothstep(boost_range.x, boost_range.y, rpm)
	var request := throttle * available
	boost = move_toward(boost, request, dt / (spool_s if request > boost else .12))
	return clutch * full_torque(rpm) * throttle * (1 - turbo_share * maxf(0, available-boost))
