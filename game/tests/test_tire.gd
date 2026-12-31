extends SceneTree

const Tire := preload("res://scripts/tire.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var failures := 0
	var tire := Tire.new()
	var rolling := Tire.EXTRA_ROLLING
	var asphalt := tire.capacity(3000.0, "asphalt")
	var gravel := tire.capacity(3000.0, "gravel")
	var grass := tire.capacity(3000.0, "grass")
	var ratio := gravel / asphalt
	print("Grip gravel/asphalt = %.3f (asphalt %.1f N, gravel %.1f N)" % [ratio, asphalt, gravel])
	if not (asphalt > gravel and gravel > grass):
		push_error("Expected asphalt > gravel > grass capacity, got %.1f / %.1f / %.1f N" % [asphalt, gravel, grass])
		failures += 1
	# Gravel rolling resistance is higher than asphalt (0.0).
	if not rolling.has("gravel") or rolling["gravel"] <= 0.0:
		push_error("Gravel missing extra rolling resistance, got %s" % [rolling])
		failures += 1
	else:
		print("Extra rolling gravel = %.3f (asphalt = %.3f)" % [rolling["gravel"], rolling.get("asphalt", 0.0)])
	print("Tire failures: ", failures)
	quit(failures)
