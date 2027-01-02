extends RefCounted

var throttle := 0.0
var brake := 0.0
var handbrake := false
var reverse := false
var steer := 0.0
var keyboard := true
var pad := -1
var key_throttle := false
var stopped_brake_time := 0.0
var brake_reverse := false

const REVERSE_STOP_MPS := .12
const REVERSE_HOLD_S := .40

static func brake_request(trigger: float) -> float:
	return pow(clampf((trigger-.03)/.97,0,1),.72)

static func throttle_request(trigger: float) -> float:
	return pow(clampf((trigger-.03)/.97,0,1),1.2)

func sample(speed: float, dt: float, planar_speed := -1.0) -> void:
	var pads := Input.get_connected_joypads()
	var device := -1 if pads.is_empty() else int(pads[0])
	if pad != device:
		throttle = 0
		reverse = false
		stopped_brake_time = 0.0
		brake_reverse = false
		pad = device
	var keys := float(Input.is_key_pressed(KEY_A)) - float(Input.is_key_pressed(KEY_D))
	keyboard = keys != 0 or pad < 0
	steer = keys if keyboard else -Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
	pedals(Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT) if pad >= 0 else 0,
		Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT) if pad >= 0 else 0,
		Input.is_key_pressed(KEY_W),Input.is_key_pressed(KEY_SHIFT),
		Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_SPACE),
		Input.is_key_pressed(KEY_CTRL) or (pad >= 0 and Input.is_joy_button_pressed(pad,JOY_BUTTON_A)),
		Input.is_key_pressed(KEY_V) or (pad >= 0 and Input.is_joy_button_pressed(pad,JOY_BUTTON_X)),
		speed,dt,planar_speed)

func pedals(rt: float, lt: float, gas: bool, partial: bool, stop: bool,
		rear: bool, back: bool, speed: float, dt: float, planar_speed := -1.0) -> void:
	brake = 1.0 if stop else brake_request(lt)
	handbrake = rear
	var stopped := maxf(absf(speed), planar_speed) < REVERSE_STOP_MPS
	if brake > 0 and not gas and rt <= .03 and not rear and not back:
		stopped_brake_time = stopped_brake_time + dt if stopped else 0.0
		brake_reverse = brake_reverse or stopped_brake_time >= REVERSE_HOLD_S
	else:
		stopped_brake_time = 0.0
		brake_reverse = false
	if brake_reverse:
		brake = 0.0
	reverse = brake_reverse or (back and brake == 0 and (reverse or absf(speed) < .35))
	if reverse:
		throttle = 0.0
		return
	if brake > 0 or back or speed < -.35:
		throttle = 0
		return
	var target := throttle_request(rt)
	if gas or target > 0:
		key_throttle = gas
	if gas:
		target = .45 if partial else 1.
	var ramp := .45 if key_throttle else (.08 if target > throttle else .05)
	throttle = move_toward(throttle,target,dt/ramp)

func drive() -> float:
	return -.35 if reverse else throttle

func arcade_speed(speed: float, accel: float, decel: float, drag: float, dt: float) -> float:
	if brake > 0 or handbrake:
		return move_toward(speed,0,decel*maxf(brake,.5 if handbrake else 0)*dt)
	if drive() == 0:
		return move_toward(speed,0,drag*dt)
	return speed + drive()*accel*dt

func hud(input: float) -> String:
	var device := Input.get_joy_name(pad) if pad >= 0 else "No gamepad"
	return "W · accelerate    A/D · steer    S or Space · brake    Ctrl · handbrake    V · reverse\n%s   Throttle %3.0f%%   Brake %3.0f%%   Steer %+.0f%%	%s %s" % [
		device,throttle*100,brake*100,input*100,"Gear R" if reverse else "","HANDBRAKE" if handbrake else ""]
