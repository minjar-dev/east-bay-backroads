extends SceneTree

const Powertrain := preload("res://scripts/powertrain.gd")
const Controls := preload("res://scripts/controls.gd")
const DT := 1.0 / 120
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func _initialize() -> void:
	var p := Powertrain.new()
	var c := Controls.new()
	for knot in [[1000,140],[2000,230],[3000,370],[4000,508],[4250,508],[4500,508],
			[5000,500],[5500,465],[6000,427],[6500,390],[7000,350],[7200,325]]:
		check(is_equal_approx(p.full_torque(knot[0]), knot[1]), "Torque at %d rpm" % knot[0])
	p.step(c, Vector4.ZERO, DT, 0)
	check(p.rpm == 900 and p.gear == 1 and p.drive_nm == Vector4.ZERO, "Idle without creep")
	p.automatic = false
	c.throttle = 1
	var rolling := Vector4.ONE * 20
	for tick in 60:
		p.step(c, rolling, DT, rolling.x)
	check(p.boost == 0, "No boost below onset")
	rolling = Vector4.ONE * 34
	p.step(c, rolling, DT, rolling.x)
	var cold := p.drive_nm
	for tick in 29:
		p.step(c, rolling, DT, rolling.x)
	check(p.boost < 1, "Turbo builds progressively")
	for tick in 24:
		p.step(c, rolling, DT, rolling.x)
	check(p.boost == 1 and p.drive_nm.x > cold.x, "Full boost by 450 ms")
	check(absf(p.drive_nm.x - 1125.2) < 1 and absf(p.drive_nm.z - 1687.8) < 1,
			"508 Nm in first, final drive, losses and 40/60 split")
	check(p.drive_nm.x == p.drive_nm.y and p.drive_nm.z == p.drive_nm.w, "Straight line split")
	p.step(c, Vector4(34,34,36,32), DT, 0)
	check(p.drive_nm.z < p.drive_nm.w and absf(p.drive_nm.z+p.drive_nm.w-3375.6)<2,
			"Rear diff transfers torque to slower wheel")
	p.step(c, Vector4(36,36,32,32), DT, 34)
	check(p.drive_nm.x < cold.x and absf(p.drive_nm.dot(Vector4.ONE) - 5626) < 2,
			"Center diff moves torque rearward without changing total")
	c.throttle = 0
	p.step(c, Vector4(36,32,36,32), DT, 34)
	check(p.drive_nm.x < p.drive_nm.y and p.drive_nm.z < p.drive_nm.w and p.drive_nm.w < 0,
			"Both diffs resist wheel speed differences on overrun")
	c.throttle = 1
	p.step(c, Vector4.ONE * 65, DT, 0)
	check(p.rpm == 7200 and p.drive_nm == Vector4.ZERO, "Limiter cuts drive")
	for ratio in [1.89,1.30,.97,.74]:
		p.shift(1)
		p.step(c, Vector4.ONE * 65, DT, 65)
		check(p.drive_nm == Vector4.ZERO, "Unloaded during shift")
		for tick in 60:
			p.step(c, Vector4.ONE * 65, DT, 65)
		check(absf(p.rpm - 65 * ratio * 4.11 * 60 / TAU) < 1, "Rev match")
	p.shift(1)
	check(p.gear == 5, "Five forward speeds")
	p.step(c, Vector4.ONE * 200, DT, 200)
	p.shift(-1)
	check(p.gear == 5, "Reject downshift beyond redline")
	p.step(c, Vector4.ONE * 100, DT, 100)
	p.shift(-1)
	for tick in 60:
		p.step(c, Vector4.ONE * 100, DT, 100)
	check(p.gear == 4 and absf(p.rpm - 3807) < 2, "Sequential downshift")
	c.brake = 1
	p.step(c, rolling, DT, rolling.x)
	check(p.drive_nm == Vector4.ZERO, "Brake overrides throttle")
	check(is_equal_approx(p.brake_nm.x / (p.brake_nm.x+p.brake_nm.z), .65), "Service bias")
	c.brake = 0
	c.handbrake = true
	p.step(c, rolling, DT, rolling.x)
	check(p.brake_nm.x == 0 and p.brake_nm.z > 0, "Rear handbrake")
	p.reset(0)
	check(p.rpm == 900 and p.gear == 1 and p.boost == 0 and p.drive_nm == Vector4.ZERO,
			"Reset clears driveline")
	print("Powertrain failures: ", failures)
	quit(int(failures > 0))
