extends SceneTree

const Tire := preload("res://scripts/tire.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var failures := 0
	var tire := Tire.new()
	var rolling := Tire.EXTRA_ROLLING
	# Gravel grip is 0.70-0.80x asphalt (tuned to 0.75).
	var asphalt := tire.capacity(3000.0, "asphalt")
	var gravel := tire.capacity(3000.0, "gravel")
	var ratio := gravel / asphalt
	print("Grip gravel/asphalt = %.3f (asphalt %.1f N, gravel %.1f N)" % [ratio, asphalt, gravel])
	if ratio < 0.70 or ratio > 0.80:
		push_error("Gravel grip ratio %.3f outside 0.70-0.80" % ratio)
		failures += 1
	# Gravel rolling resistance is higher than asphalt (0.0).
	if not rolling.has("gravel") or rolling["gravel"] <= 0.0:
		push_error("Gravel missing extra rolling resistance, got %s" % [rolling])
		failures += 1
	else:
		print("Extra rolling gravel = %.3f (asphalt = %.3f)" % [rolling["gravel"], rolling.get("asphalt", 0.0)])
	print("Tire failures: ", failures)
	quit(failures)
