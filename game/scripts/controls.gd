extends RefCounted

var throttle := 0.0
var brake := 0.0
var handbrake := false
var reverse := false
var steer := 0.0
var keyboard := true
var pad := -1
var key_throttle := false

static func brake_request(trigger: float) -> float:
	return pow(clampf((trigger-.03)/.97,0,1),.72)

static func throttle_request(trigger: float) -> float:
	return pow(clampf((trigger-.03)/.97,0,1),1.2)

func sample(speed: float, dt: float) -> void:
	var pads := Input.get_connected_joypads()
	var device := -1 if pads.is_empty() else int(pads[0])
	if pad != device:
		throttle = 0
		reverse = false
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
		speed,dt)

func pedals(rt: float, lt: float, gas: bool, partial: bool, stop: bool,
		rear: bool, back: bool, speed: float, dt: float) -> void:
	brake = 1.0 if stop else brake_request(lt)
	handbrake = rear
	# Hold-brake-at-rest reverse:
	#   hold the brake while stopped   -> engage reverse gear, HUD shows "R",
	#                                     reverse persists while the car backs up
	#   release the brake              -> disengage reverse immediately
	#   throttle then controls reverse speed (negative drive) or forward drive
	if brake > 0 and absf(speed) < 0.35:
		reverse = true
	elif brake == 0:
		reverse = false
	# While braking in forward drive there is no throttle; in reverse the
	# driver may throttle backward against the held brake.
	if brake > 0 and not reverse:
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
	if reverse:
		return -throttle   # reverse: throttle drives backward; zero holds in place
	return throttle

func arcade_speed(speed: float, accel: float, decel: float, drag: float, dt: float) -> float:
	if brake > 0 and not reverse:
		return move_toward(speed,0,decel*maxf(brake,.5 if handbrake else 0)*dt)
	if handbrake:
		return move_toward(speed,0,decel*.5*dt)
	var d := drive()
	if d == 0:
		return move_toward(speed,0,drag*dt)
	return speed + d*accel*dt

func hud(input: float) -> String:
	var device := Input.get_joy_name(pad) if pad >= 0 else "No gamepad"
	return "W · accelerate    A/D · steer    S or Space · brake    Ctrl · handbrake    V · reverse\n%s   Throttle %3.0f%%   Brake %3.0f%%   Steer %+.0f%%	%s %s" % [
		device,throttle*100,brake*100,input*100,"R" if reverse else "","HANDBRAKE" if handbrake else ""]
