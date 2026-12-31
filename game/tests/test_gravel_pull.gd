extends SceneTree

const Chassis := preload("res://scripts/chassis.gd")
const SPEED := 20.0

class PullCar extends Chassis:
	# Bit per wheel: force that wheel's contact to report "gravel".
	var gravel_mask := 0

	func surface_at(_body: Object, point: Vector3) -> String:
		for i in 4:
			if wheels[i].point == point:
				return "gravel" if gravel_mask & (1 << i) else "asphalt"
		return "asphalt"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	var failures := 0
	var base := await coast(0)
	var one := await coast(1 << 3)   # RR on gravel
	var side := await coast((1 << 2) | (1 << 3))  # rear axle on gravel
	print("Baseline all-asphalt:   speed loss %.3f m/s, peak yaw %.2f deg" % [base.x, base.y])
	print("One wheel on gravel:    speed loss %.3f m/s, peak yaw %.2f deg" % [one.x, one.y])
	print("Rear axle on gravel:    speed loss %.3f m/s, peak yaw %.2f deg" % [side.x, side.y])
	# One wheel on gravel must pull: yaw clearly above baseline and at least 2 deg.
	if one.y <= 2.0 or one.y <= base.y:
		push_error("One gravel wheel did not pull (yaw %.2f deg, baseline %.2f deg)" % [one.y, base.y])
		failures += 1
	# Gravel wheel must drag: loses more speed than the all-asphalt baseline.
	if one.x <= base.x:
		push_error("Gravel wheel did not drag (loss %.3f m/s, baseline %.3f m/s)" % [one.x, base.x])
		failures += 1
	print("Gravel pull failures: ", failures)
	quit(failures)

func coast(mask) -> Vector2:
	var car := PullCar.new()
	car.gravel_mask = mask
	car.position.y = car.com_height
	car.linear_velocity = Vector3.FORWARD * SPEED
	root.add_child(car)
	car.controls.brake = 0.0
	var yaw := 0.0
	for tick in 240:
		await physics_frame
		yaw = maxf(yaw, absf(rad_to_deg(car.rotation.y)))
		if car.linear_velocity.length() < 0.05:
			break
	var loss := SPEED - car.linear_velocity.length()
	car.free()
	return Vector2(loss, yaw)
