extends SceneTree

# godot --headless --path game --fixed-fps 60 -s ../tools/tests/coupe_drive.gd
# Pass -- --baseline to exercise the unmodified controller.
func _initialize() -> void:
	run.call_deferred()

func press(code: Key, down: bool) -> void:
	if Input.is_key_pressed(code) == down:
		return
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = down
	Input.parse_input_event(key)

func flat(p: Vector3) -> Vector3:
	return Vector3(p.x,0,p.z)

func fail(reason: String) -> void:
	push_error(reason)
	quit(1)

func run() -> void:
	# This fixture exercises the original arcade controller and terrain sampler.
	var world := preload("res://scenes/main.tscn").instantiate()
	world.start_arcade = true
	root.add_child(world)
	current_scene = world
	var car = current_scene.get_node("car")
	var model = car.get_node("car_mesh")
	var camera := root.get_camera_3d()
	var baseline := "--baseline" in OS.get_cmdline_user_args()
	if not baseline and (model is MeshInstance3D or not current_scene.has_node("Roadside") or current_scene.get_node("Roadside").get_child_count() == 0):
		return fail("Expected the coupe and roadside scenery")
	var path: Array[Vector3] = car.centerline
	# Find the sharpest turn from route geometry, independent of OSM node IDs.
	var junction := 1
	var sharpest := 0.0
	for n in range(1, path.size()-1):
		var bend := flat(path[n]-path[n-1]).angle_to(flat(path[n+1]-path[n]))
		if bend > sharpest:
			sharpest = bend
			junction = n
	var i := 0
	var worst := 0.0
	var max_gap := 0.0
	var left := false
	var right := false
	var reverse := false
	var captured := false
	var pivoting := false
	var reversing := false
	var trace := PackedFloat32Array()
	var last_pos: Vector3 = car.position
	var roll := 0.0
	for tick in 667 * Engine.physics_ticks_per_second:
		await physics_frame
		var pos := flat(car.position)
		var forward: Vector3 = -car.basis.z
		while i < path.size()-2 and (pos-flat(path[i+1])).dot(flat(path[i+1]-path[i])) >= 0:
			i += 1
		var end := flat(path[i+1])
		var closest := Geometry3D.get_closest_point_to_segment(pos, flat(path[i]), end)
		var error := pos.distance_to(closest)
		worst = maxf(worst,error)
		if error>3.5 or not camera.global_transform.is_finite():
			return fail("Lost route at %s, error %.3f m" % [i,error])
		var cam := camera.global_transform
		trace.append_array([pos.x, car.position.y, pos.z, car.yaw, car.speed])
		for axis in [cam.origin, cam.basis.x, cam.basis.y, cam.basis.z]:
			trace.append_array([axis.x, axis.y, axis.z])
		if not baseline:
			if not model.has_node("FrontLeft") or model.hubs.size() != 4:
				return fail("Expected the Astra wheel pivots")
			var step: Vector3 = car.position-last_pos
			roll = fposmod(roll + step.dot(forward)/0.315, TAU)
			last_pos = car.position
			for hub in model.hubs:
				var wheel: MeshInstance3D = hub.get_node("Wheel")
				var center: Vector3 = hub.global_position
				if tick==0:
					if (absf(absf(hub.position.x)-0.74)>0.0001
							or absf(absf(hub.position.z)-1.26)>0.0001
							or absf(wheel.get_aabb().size.y-0.63)>0.0001):
						return fail("Wheel dimensions")
				if hub.position.z < 0 and absf(hub.rotation.y)>0.0001:
					return fail("Rear steer")
				left = left or hub.rotation.y>0.1
				right = right or hub.rotation.y< -0.1
				reverse = reverse or car.speed< -1
				if wheel.basis.y.distance_to(Vector3(0,cos(roll),sin(roll)))>0.002:
					return fail("Wheel rotation at tick %d expected %f actual %s"%[tick,roll,wheel.basis.y])
				# Compare incremental rotation to avoid accumulating float error.
				if hub == model.hubs.back():
					roll = atan2(wheel.basis.y.z,wheel.basis.y.y)
				if tick % 10 == 0:
					var gap := absf(center.y-0.315-car.sample_ground_height(center.x,center.z))
					max_gap = maxf(max_gap,gap)
		if not captured and i>=junction+85:
			captured = true
			if DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				if root.get_texture().get_image().save_png("user://McEwen.png") != OK:
					return fail("Could not save McEwen.png")
				print(ProjectSettings.globalize_path("user://McEwen.png"))
		if i==path.size()-2 and pos.distance_to(end)<0.7:
			print("FINISH tick=", tick, " points=", path.size(), " peak XZ error=", worst,
				" contact error=", max_gap, " trace=", hash(trace),
				" steer L/R=", left, "/", right, " reverse=", reverse)
			if not baseline and (not left or not right or not reverse or max_gap>0.005):
				return fail("Wheel checks")
			quit()
			return
		# The Port Costa hairpin needs a multi-point turn at stock steering lock.
		var corner := flat(path[junction])
		if i<junction and pos.distance_to(corner)<1.0:
			pivoting = true
		# Interpolate a fixed lookahead along the road, even on long edges.
		var target := closest
		var remaining := 7.5
		for j in range(i + 1, path.size()):
			var next := flat(path[j])
			var length := target.distance_to(next)
			target = target.move_toward(next, remaining)
			remaining -= length
			if remaining <= 0 or j == junction:
				break
		if pivoting:
			target = flat(path[junction+1])
			if absf(forward.signed_angle_to((target-pos).normalized(),Vector3.UP))<0.06:
				pivoting = false
				i = junction
			if car.speed>6:
				reversing = true
			elif car.speed< -6:
				reversing = false
		var angle := forward.signed_angle_to((target-pos).normalized(),Vector3.UP)
		var desired := 4.0 if i<junction and pos.distance_to(corner)<15 else 17.0
		var back: bool = pivoting and reversing
		if back:
			angle = -angle
		# Brake through each direction change until the lock has reversed.
		var wind_up: bool = pivoting and absf(angle) > .3 and car.steering.input * signf(angle) < .95
		press(KEY_W, not wind_up and not back and car.speed >= -.35 and car.speed < desired)
		var brake: bool = car.speed > .3 if back else car.speed < -.3 or car.speed > desired + 1
		press(KEY_S, wind_up or brake)
		press(KEY_V, back)
		# Let the keys return to neutral before the car overshoots the target.
		angle -= car.steering.input * .16
		press(KEY_A, angle > .012)
		press(KEY_D, angle < -.012)
	fail("Timed out at segment %s"%i)
