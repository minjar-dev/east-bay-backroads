extends SceneTree

const Controls := preload("res://scripts/controls.gd")
const Steering := preload("res://scripts/steering.gd")
const DT := 1.0/120
var failed := false

func check(actual: float, expected: float) -> void:
	if absf(actual-expected) > .01:
		push_error("Expected %s got %s" % [expected,actual])
		failed = true

func _initialize() -> void:
	var c := Controls.new()
	var s := Steering.new()
	for i in 5:
		var x := i*.25
		for tick in 120:
			c.pedals(x,0,false,false,false,false,false,0,DT)
			s.step(x,false,0,0,0,DT)
		check(c.throttle,[0,.17,.42,.70,1][i])
		check(s.input,[0,.11,.35,.65,1][i])
		print(c.hud(s.input))
		# Holding the brake at rest engages reverse; with no throttle request
		# (rt = 0) throttle decays to zero rather than being forced off.
		for tick in 120:
			c.pedals(0,x,false,false,false,false,false,0,DT)
		check(c.brake,[0,.35,.59,.81,1][i])
		check(c.throttle,0)
		check(float(c.reverse),float(i > 0))   # holding brake at rest engages reverse
		print(c.hud(-s.input))
	c.pedals(.03,.03,false,false,false,false,false,0,DT)
	check(c.throttle+c.brake,0)
	s = Steering.new()
	check(s.step(-.05,false,0,0,0,DT),0)
	for tick in 54:
		c.pedals(0,0,true,false,false,false,false,0,DT)
		s.step(1,true,0,0,0,DT)
		if tick == 26:
			check(c.throttle,.5)
		if tick == 29:
			check(s.input,1)
	check(c.throttle,1)
	s = Steering.new()
	for tick in 12:
		s.step(-1,false,20,12,0,DT)
	check(s.input,-1)
	for i in 8:
		check(s.limit_deg([0,20,40,60,80,100,120,150][i]*.44704),[35,31,22,15,10,7,5,3.5][i])
	for v in [-5.,5.]:
		var speed: float = v
		for tick in 300:
			c.pedals(0,0,false,false,true,false,false,speed,DT)
			speed = c.arcade_speed(speed,40,60,8,DT)
		check(speed,0)
	c.pedals(0,0,false,false,false,true,false,0,DT)
	check(float(c.handbrake),1)
	check(float(c.reverse),0)   # handbrake alone does not engage reverse
	print("Input checks passed: ",not failed)
	quit(int(failed))
