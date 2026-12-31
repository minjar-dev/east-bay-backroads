extends SceneTree

const Effects := preload("res://scripts/drift_fx.gd")
const Chassis := preload("res://scripts/chassis.gd")
const DT := 1.0 / 120
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var camera := Camera3D.new()
	camera.fov = 60
	root.add_child(camera)
	var fx := Effects.new()
	root.add_child(fx)
	fx.setup(camera)
	var tires: Array[Chassis.Wheel] = []
	for i in 4:
		var wheel := Chassis.Wheel.new()
		wheel.contact = true
		wheel.normal = Vector3.UP
		wheel.load_n = 3000
		wheel.velocity.y = 4.0
		wheel.tire.force = Vector2(2400, -2400)
		wheel.tire.surface = "asphalt"
		wheel.tire.angle_deg = 14 if i < 2 else 8
		wheel.point.x = i
		tires.append(wheel)
	for i in 20:
		fx.step(DT, 18, tires)
	check(fx.puff_count == 0 and camera.fov == 60 and not fx.lines.visible, "clean cruise")
	var rear := tires[2]
	rear.tire.angle_deg = -20
	for ground in ["air", "grass", "dirt"]:
		rear.tire.surface = ground
		fx.step(DT, 20, tires)
	rear.tire.surface = "paint"
	rear.contact = false
	fx.step(DT, 20, tires)
	rear.contact = true
	rear.load_n = 0
	fx.step(DT, 20, tires)
	rear.load_n = 2000
	fx.step(DT, 5, tires)
	fx.step(DT, -30, tires)
	check(fx.puff_count == 0 and fx.mark_count == 0, "invalid contact or speed")
	# Gravel raises dust puffs but no tread marks.
	rear.tire.surface = "gravel"
	fx.step(DT, 20, tires)
	check(fx.puff_count > 0 and fx.smoke.puffs[0].gravel_dust and fx.mark_count == 0,
			"gravel raises dust without tread marks")
	rear.tire.surface = "paint"
	fx.step(DT, 25, tires)
	check(camera.fov > 60 and camera.fov < 66 and fx.lines.visible, "speed effect eases in")
	rear.point.z -= .5
	fx.step(DT, 25, tires)
	check(fx.puff_count > 0 and fx.mark_count == 1, "only rear left slipping on paint")
	rear.contact = false
	fx.step(DT, 25, tires)
	rear.contact = true
	rear.point.z -= .5
	fx.step(DT, 25, tires)
	rear.point.z -= 50
	fx.step(DT, 25, tires)
	check(fx.mark_count == 1, "no bridging missing contact or teleport")
	tires[3].tire.angle_deg = 20
	for tick in 720:
		for w in tires:
			w.point.z -= .25
		fx.step(DT, 30, tires)
	check(camera.fov > 65.9 and camera.fov <= 66, "capped FOV")
	print("Sustained drift: ", fx.puff_count, " puffs, ", fx.mark_count, " marks, FOV ", camera.fov)
	check(fx.puff_count > 0 and fx.puff_count <= 24 and fx.mark_count > 0 and fx.mark_count <= 160, "bounded trails")
	for tick in 72:
		fx.step(DT, -30, tires)
	check(fx.puff_count == 0 and fx.mark_count > 0, "tracks outlast smoke")
	for tick in 288:
		fx.step(DT, 0, tires)
	check(fx.mark_count == 0 and camera.fov == 60 and not fx.lines.visible, "fully expired")
	fx.step(DT, 30, tires)
	rear.point.z -= .5
	fx.step(DT, 30, tires)
	fx.clear()
	check(fx.puff_count == 0 and fx.mark_count == 0 and camera.fov == 60 and not fx.lines.visible, "reset")
	# Longitudinal overspeed can smoke at walking speed with zero slip angle.
	fx.clear()
	for w in tires:
		w.tire.angle_deg = 0
		w.tire.ratio = .65
		w.tire.omega = 8.0 / Chassis.Coupe.R
		w.velocity.x = 1
	var feedback := preload("res://scripts/traction_feedback.gd").new()
	for tick in 30:
		fx.step(DT, 1, tires)
		feedback.step(tires, DT)
	check(fx.puff_count == 0 and feedback.squeal == 0, "Unpowered wheel overspeed is quiet")
	var front := tires[0]
	front.drive_direction = 1
	front.tire.surface = "gravel"
	for tick in 30:
		fx.step(DT, 1, tires)
		feedback.step(tires, DT)
	check(fx.puff_count == 0 and feedback.squeal == 0, "No burnout cues on gravel")
	front.tire.surface = "asphalt"
	front.tire.ratio = -.65
	for tick in 30:
		fx.step(DT, 1, tires)
		feedback.step(tires, DT)
	check(fx.puff_count == 0 and feedback.squeal == 0, "A slowing tread is not a burnout")
	front.tire.ratio = .65
	front.tire.omega = (1.0 + .65 * 1.5) / Chassis.Coupe.R
	for tick in 30:
		fx.step(DT, 1, tires)
		feedback.step(tires, DT)
	check(fx.puff_count > 0 and fx.mark_count == 0 and feedback.squeal > .5,
			"One powered tire screeches at zero contact movement during a torque cut")
	front.point.z -= .4
	fx.step(DT, 1, tires)
	check(fx.mark_count == 1 and not fx.lines.visible, "One powered front contact lays one mark")
	front.tire.ratio = .12
	for tick in 60:
		fx.step(DT, 1, tires)
		feedback.step(tires, DT)
	check(fx.puff_count == 0 and fx.mark_count == 1 and feedback.squeal < .05,
			"Hook-up stops burnout cues and leaves the track")
	rear.drive_direction = 1
	var previous_sample := Vector4.ZERO
	for ratio in [.50, 4.0]:
		fx.clear()
		feedback = preload("res://scripts/traction_feedback.gd").new()
		rear.tire.ratio = ratio
		rear.tire.omega = (1.0 + ratio * 1.5) / Chassis.Coupe.R
		fx.step(DT, 1, tires)
		var puff := fx.smoke.puffs[(fx.smoke.next_puff + fx.smoke.PUFFS - 1) % fx.smoke.PUFFS]
		var size := puff.width
		var alpha := puff.opacity
		rear.point.z -= .4
		for tick in 30:
			fx.step(DT, 1, tires)
			feedback.step(tires, DT)
		var sample := Vector4(size, alpha, fx.mark_alpha[0], feedback.squeal)
		if ratio < 1:
			previous_sample = sample
			check(fx.emissions.z == 1, "Light slip emits isolated wisps")
		else:
			check(sample.x > previous_sample.x * 2 and sample.y > previous_sample.y * 2
					and sample.z > previous_sample.z * 2 and sample.w > previous_sample.w
					and fx.emissions.z >= 2,
					"Burnout grows puff size, opacity, frequency, mark opacity and screech")
		# Sustained RWD drift: turned but unpowered front wheels stay smoke-free;
		# only the rear (powered) axle drifts. Front smokes only under an AWD split.
		fx.clear()
		for i in range(tires.size()):
			tires[i].contact = true
			tires[i].load_n = 3000.0
			tires[i].tire.surface = "asphalt"
			tires[i].drive_direction = 1.0 if i >= 2 else 0.0
			tires[i].tire.angle_deg = 20 if i < 2 else 8
			tires[i].tire.ratio = 2.0 if i >= 2 else 0.0
			tires[i].tire.omega = (30.0 if i >= 2 else 0.0) / Chassis.Coupe.R
			tires[i].tire.force.x = 2400.0 if i >= 2 else 0.0
			tires[i].velocity.x = 0.0
		for tick in 120:
			fx.step(DT, 30, tires, 0.0)
		check(fx.emissions.x == 0 and fx.emissions.y == 0, "Front wheels stay smoke-free in sustained RWD drift")
		check(fx.emissions.z + fx.emissions.w > 0, "Rear axle still drift-smokes in RWD")
	print("Drift FX failures: ", failures)
	quit(int(failures != 0))
