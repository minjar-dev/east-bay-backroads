shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://assets/gold.gdshaderinc"

void fragment() {
	ALBEDO = COLOR.rgb;
}
