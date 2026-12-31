extends SceneTree

# Apply a steering sweep at three entry speeds. Measure acceleration
# perpendicular to travel and only count samples within 1 m/s of the target.
const Chassis := preload("res://scripts/chassis.gd")
const HZ := 120.0
const SPEEDS := [15.0, 25.0, 35.0]
const HIGH_SPEED_MIN_G := 1.05

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	var failures := 0
	for target: float in SPEEDS:
		var car := Chassis.new()
		car.position.y = car.com_height
		car.linear_velocity = Vector3.FORWARD * target
		car.keyboard_request = false
		car.drag_n_per_mps2 = 0.0
		car.rolling_coefficient = 0.0
		root.add_child(car)
		var previous := car.linear_velocity
		var peak := 0.0
		var peak_speed := 0.0
		for tick in int(HZ * 2.5):
			await physics_frame
			var velocity := car.linear_velocity.slide(Vector3.UP)
			var speed := velocity.length()
			if tick > HZ * 0.25 and absf(speed - target) <= 1.0:
				var lateral_g := absf((velocity - previous).dot(velocity.normalized().cross(Vector3.UP)))
				lateral_g *= HZ / Chassis.G
				if lateral_g > peak:
					peak = lateral_g
					peak_speed = speed
			previous = velocity
			car.steer_request = minf(1.0, maxf(0.0, tick / HZ - 0.25) * 0.8)
		car.free()
		print("Lateral g: %.0f m/s target, %.3f g peak at %.2f m/s" % [target, peak, peak_speed])
		var minimum := HIGH_SPEED_MIN_G if target == SPEEDS[-1] else 0.95
		if peak < minimum or peak > 1.10:
			push_error("Peak at %.0f m/s must be between %.2f g and 1.10 g" % [target, minimum])
			failures += 1
	quit(int(failures > 0))
