shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://assets/gold.gdshaderinc"

uniform bool last_light = false;

void fragment() {
	// Remap the existing oak-to-grass vertex palette for dusk.
	ALBEDO = last_light ? COLOR.rgb * mix(vec3(0.286, 0.313, 1.269),
		vec3(0.409, 0.393, 1.183), smoothstep(0.22, 0.92, COLOR.r)) : COLOR.rgb;
}
