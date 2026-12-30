extends RefCounted

const LIMITS := [Vector2(0,35),Vector2(20,31),Vector2(40,22),Vector2(60,15),
	Vector2(80,10),Vector2(100,7),Vector2(120,5),Vector2(150,3.5)]
var input := 0.0
var keyboard := true
var angle := 0.0

func limit_deg(speed: float) -> float:
	var mph := absf(speed)/.44704
	for i in range(1,LIMITS.size()):
		var a: Vector2 = LIMITS[i-1]
		var b: Vector2 = LIMITS[i]
		if mph <= b.x:
			return lerpf(a.y,b.y,smoothstep(a.x,b.x,mph))
	return 3.5

# Positive steer and yaw turn left. Positive sideslip means travel to
# the right of the nose, so the driver needs right lock to recover.
func step(raw: float, keys: bool, speed: float, slip_deg: float, yaw: float, dt: float) -> float:
	var target := clampf(raw,-1,1)
	if not keys:
		target = signf(target)*pow(maxf(0,(absf(target)-.05)/.95),1.4)
	if target != 0:
		keyboard = keys
	var time := .25 if keyboard else .15
	if is_zero_approx(target) or (target*input > 0 and absf(target) < absf(input)):
		time = .16 if keyboard else .12
	elif not keyboard and (input*target < 0 or (target*slip_deg < 0 and absf(slip_deg)>7)):
		time = .10
	input = move_toward(input,target,dt/time)
	var lock := limit_deg(speed)
	if input*slip_deg < 0 and speed > 3:
		var recovery := smoothstep(7,25,absf(slip_deg))*smoothstep(.1,1.0,absf(yaw))
		lock = lerpf(lock,35,recovery)
	angle = deg_to_rad(lock)*input
	return angle
