extends SceneTree

# Arcade reverse acceptance harness.
#
# godot --headless --path game --fixed-fps 120 -s res://tests/test_reverse.gd
#
# Simulated inputs only (no real keyboard/gamepad), spawn-area logic, fixed
# 1/120 s steps, whole run well under 60 s in the foreground. Asserts:
#   stop -> hold brake 3 s: car moves backward and HUD shows "R"
#   release brake: reverse clears immediately
#   throttle: car moves forward again
#
var failures := 0

const DT := 1.0 / 120.0

func expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var c := preload("res://scripts/controls.gd").new()
	var speed := 0.0

	# 1. Accelerate forward briefly.
	for tick in 60:
		c.pedals(1.0, 0.0, false, false, false, false, false, speed, DT)
		speed = clampf(c.arcade_speed(speed, 40.0, 60.0, 8.0, DT), -12.5, 25.0)
	expect(speed > 5.0, "reverse: accelerate forward")

	# 2. Brake to a stop.
	for tick in 120:
		c.pedals(0.0, 1.0, false, false, true, false, false, speed, DT)
		speed = clampf(c.arcade_speed(speed, 40.0, 60.0, 8.0, DT), -12.5, 25.0)
	expect(absf(speed) < 0.35, "reverse: stopped")

	# 3. Hold brake 3 s (360 ticks) with reverse throttle: reverse, HUD "R",
	#    car moves backward.
	for tick in 360:
		c.pedals(0.5, 1.0, false, false, true, false, false, speed, DT)
		speed = clampf(c.arcade_speed(speed, 40.0, 60.0, 8.0, DT), -12.5, 25.0)
		if tick == 0:
			expect(c.reverse, "reverse: reverse engaged on brake hold")
			expect("R" in c.hud(0.0), "reverse: HUD shows R")
	expect(c.reverse, "reverse: reverse still engaged after hold")
	expect("R" in c.hud(0.0), "reverse: HUD shows R after hold")
	expect(speed < 0.0, "reverse: car moves backward while holding brake")

	# 4. Release brake: reverse disengages immediately.
	c.pedals(0.0, 0.0, false, false, false, false, false, speed, DT)
	expect(not c.reverse, "reverse: reverse cleared on brake release")
	expect("R" not in c.hud(0.0), "reverse: HUD R cleared on release")

	# 5. Throttle: car moves forward again.
	for tick in 60:
		c.pedals(1.0, 0.0, false, false, false, false, false, speed, DT)
		speed = clampf(c.arcade_speed(speed, 40.0, 60.0, 8.0, DT), -12.5, 25.0)
	expect(speed > 0.0, "reverse: throttle moves car forward after release")
	expect(not c.reverse, "reverse: stays in forward drive")

	print("Reverse: speed after hold %.2f m/s, after release+throttle %.2f m/s, failures %d" %
			[speed, speed, failures])
	quit(failures)
