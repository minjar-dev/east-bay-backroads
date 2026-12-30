extends Control

var values := PackedFloat32Array([0, 0, 0, 0])
var colors := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
var peak := 0.0

func _draw() -> void:
	draw_rect(Rect2(0, 0, 132, 64), Color(0.06, .06, .09, .72), true)
	for i in 4:
		var x := 8.0 + (i % 2) * 62.0
		var y := 8.0 + (i / 2) * 26.0
		draw_rect(Rect2(x, y, 54, 16), Color(.12, .12, .16, .9), true)
		draw_rect(Rect2(x, y, 54 * clampf(values[i], 0, 1), 16), colors[i], true)
		draw_string(ThemeDB.fallback_font, Vector2(x + 3, y + 12), ["FL", "FR", "RL", "RR"][i],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
	draw_line(Vector2(8 + 54 * clampf(peak, 0, 1), 5),
			Vector2(8 + 54 * clampf(peak, 0, 1), 8), Color.WHITE, 2)
