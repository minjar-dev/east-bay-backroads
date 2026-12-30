shader_type spatial;
render_mode specular_disabled;
#include "res://assets/gold.gdshaderinc"

void fragment() {
	ALBEDO = vec3(0.88, 0.25, 0.125);
}
