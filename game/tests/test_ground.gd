extends SceneTree

# godot --headless --path game --script res://tests/test_ground.gd
var failures := 0

func check(label: String, actual: float, expected: float) -> void:
	if not is_equal_approx(actual, expected):
		push_error("%s: expected %f, got %f" % [label, expected, actual])
		failures += 1

func _initialize() -> void:
	var car := preload("res://scripts/car.gd").new()
	car.set_terrain({
		"rows": 2, "cols": 2, "dx": 20, "dz": 10, "x_min": -10, "z_max": 5,
		"heights": [0, 4, 6, 14],
	})
	check("bilinear midpoint", car.sample_terrain_height(0, 0), 6)
	check("northwest", car.sample_terrain_height(-10, 5), 0)
	check("southeast", car.sample_terrain_height(10, -5), 14)
	check("outside", car.sample_terrain_height(12, -6), 14)
	check("contact on diagonal", car.sample_ground_height(0, 0), 5.02)
	car.set_terrain({
		"rows": 2, "cols": 2, "dx": 20, "dz": 10, "x_min": -10, "z_max": 5,
		"heights": [0, 4, 6, 10],
	})
	car.centerline.append(Vector3(0, 10, 5))
	car.centerline.append(Vector3(0, 20, -5))
	car.road_half_width = 3.5
	check("road", car.sample_ground_height(0, 0), 15)
	check("edge", car.sample_ground_height(-3.5, 0), 15)
	check("half shoulder", car.sample_ground_height(4, 0), 10.4)
	check("shoulder end", car.sample_ground_height(-4.5, 0), 4.1)
	check("off-road slope", car.sample_ground_height(10, -5), 10)
	check("past flat road end", car.sample_ground_height(0, -6), 8)
	check("box clearance", car.road_height_offset, 0.5)
	car.free()
	if "--drive" in OS.get_cmdline_user_args():
		_drive.call_deferred()
	else:
		_finish()

# Add -- --drive with generated assets present to cross a real shoulder.
func _drive() -> void:
	var car := preload("res://scripts/car.gd").new()
	var pivot := Node3D.new()
	pivot.name = "camera_pivot"
	var cam := Camera3D.new()
	cam.name = "chase_camera"
	pivot.add_child(cam)
	car.add_child(pivot)
	root.add_child(car)
	if car.heights.is_empty() or car.centerline.size() < 2:
		push_error("Generate the road and carved terrain before --drive.")
		quit(1)
		return
	var start := Vector3.ZERO
	var longest := Vector3.ZERO
	for i in range(1, car.centerline.size()):
		var edge := car.centerline[i] - car.centerline[i - 1]
		edge.y = 0.0
		if edge.length_squared() > longest.length_squared():
			start = car.centerline[i].lerp(car.centerline[i - 1], 0.5)
			longest = edge
	car.position = start + Vector3.UP * 0.5
	car.yaw = atan2(longest.z, -longest.x)
	car.speed = 15.0
	car.friction = 0.0
	var samples := 0
	var max_error := 0.0
	var grid := car.grid_size
	for frame in range(120):
		await physics_frame
		var p := car.position
		if Vector2(p.x - start.x, p.z - start.z).length() > 4.5:
			# Independent triangle reference from the grid's NE-SW split.
			var c := (p.x - car.northwest.x) / car.spacing.x
			var r := (car.northwest.y - p.z) / car.spacing.y
			var index := int(r) * grid.x + int(c)
			var u := c - floorf(c)
			var v := r - floorf(r)
			var y := car.heights[index] * maxf(0, 1 - u - v)
			y += car.heights[index + 1] * minf(u, 1 - v)
			y += car.heights[index + grid.x] * minf(v, 1 - u)
			y += car.heights[index + grid.x + 1] * maxf(0, u + v - 1)
			max_error = maxf(max_error, absf(p.y - 0.5 - y))
			samples += 1
	print("Drive: %d off-road frames, max contact error %.6f m, elevation change %.2f m" %
			[samples, max_error, car.position.y - 0.5 - start.y])
	if samples == 0 or max_error > 0.0201:
		failures += 1
	car.free()
	_finish()

func _finish() -> void:
	print("Ground sampling: %d failures" % failures)
	quit(failures)
