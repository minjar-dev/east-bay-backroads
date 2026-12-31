extends SceneTree

const Chassis := preload("res://scripts/chassis.gd")
const SPEED := 60 * .44704

# Keep the same contacts loose even as the car yaws across the plane.
class SplitCar extends Chassis:
	var mask := 0
	var loose := "gravel"

	func surface_at(_body: Object, point: Vector3) -> String:
		for i in 4:
			if wheels[i].point == point:
				return loose if mask & (1 << i) else "asphalt"
		return "asphalt"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	var ok := true
	var dry := Vector3.ZERO
	var prev := Vector3.ZERO
	var gravel_lateral := 0.0
	for setup in [[0,"asphalt"],[2,"gravel"],[10,"gravel"],[15,"gravel"],[15,"grass"]]:
		var result := Vector3.ZERO
		for braking in [false,true]:
			var car := SplitCar.new()
			car.mask = setup[0]
			car.loose = setup[1]
			car.position.y = car.com_height
			car.linear_velocity = Vector3.FORWARD * SPEED
			root.add_child(car)
			car.controls.brake = float(braking)
			var yaw := 0.0
			for tick in (1200 if braking else 240):
				await physics_frame
				var speed := car.linear_velocity.length()
				if braking:
					result.x += speed / 120
					yaw = maxf(yaw,absf(rad_to_deg(car.rotation.y)))
					if speed < .05:
						break
				else:
					result.z = speed
			if braking:
				ok = ok and car.linear_velocity.length() < .05
				for i in 4:
					var tire := Chassis.Tire.new()
					var load_n := car.mass * 9.81 * (.57 if i < 2 else .43) / 2
					tire.omega = SPEED / Chassis.Coupe.R
					for tick in 120:
						tire.step(Vector2(SPEED,SPEED*tan(deg_to_rad(8))),load_n,car.wheels[i].surface,1.0/120)
					result.y -= tire.force.y
				print("%s stop %.2f m yaw %.2f deg lateral %.0f N coast %.3f m/s" % [setup,result.x,yaw,result.y,result.z])
				if car.mask == 0:
					dry = result
				else:
					ok = ok and result.x > prev.x and result.y < prev.y and result.z < prev.z
				if car.mask == 15 and car.loose == "gravel":
					gravel_lateral = result.y
				if car.mask == 15 and car.loose == "grass":
					if not (dry.y > gravel_lateral and gravel_lateral > result.y):
						push_error("Expected asphalt > gravel > grass lateral force: %.0f / %.0f / %.0f N" % [dry.y, gravel_lateral, result.y])
						ok = false
				if car.mask == 10 and yaw >= 15:
					push_error("Right-pair gravel braking yaw %.2f degrees exceeded the limit" % yaw)
					ok = false
				if car.mask == 2:
					ok = ok and result.x <= dry.x*1.15 and result.y >= dry.y*.9 and yaw < 10
			car.free()
		prev = result
	quit(0 if ok else 1)
