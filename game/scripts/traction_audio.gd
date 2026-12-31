extends Node

# Two continuous procedural layers avoid retriggered one-shots.
var scrub_player := AudioStreamPlayer.new()
var squeal_player := AudioStreamPlayer.new()
var crunch_player := AudioStreamPlayer.new()
var phase := 0.0
var noise_state := 0x13579bdf

func _ready() -> void:
	for player in [scrub_player, squeal_player, crunch_player]:
		var stream := AudioStreamGenerator.new()
		stream.mix_rate = 22050
		stream.buffer_length = .12
		player.stream = stream
		add_child(player)
		player.play()

func step(feedback, speed: float, dt: float) -> void:
	_fill(scrub_player, feedback.scrub, 105.0 + 85.0 * feedback.scrub, false, dt)
	_fill(squeal_player, feedback.squeal, 430.0 + 310.0 * feedback.squeal, true, dt)
	var crunch_pitch := 180.0 + 260.0 * clampf(speed / 25.0, 0.0, 1.0)
	_fill(crunch_player, feedback.crunch, crunch_pitch, false, dt)

func _fill(player: AudioStreamPlayer, level: float, hz: float, tonal: bool, _dt: float) -> void:
	var playback := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var frames := mini(playback.get_frames_available(), 512)
	for i in frames:
		noise_state = int((1103515245 * noise_state + 12345) & 0x7fffffff)
		var noise := float(noise_state % 65536) / 32768.0 - 1.0
		phase = fposmod(phase + TAU * hz / 22050.0, TAU)
		var sample := (sin(phase) * (.72 if tonal else .18) + noise * (.28 if tonal else .82))
		playback.push_frame(Vector2.ONE * sample * level * .10)
