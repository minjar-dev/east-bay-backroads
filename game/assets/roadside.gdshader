shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://assets/gold.gdshaderinc"

void fragment() {
	// Keep oak silhouettes dark, with amber on the straw tips.
	ALBEDO = last_light ? COLOR.rgb * mix(vec3(0.286, 0.313, 1.269),
		vec3(0.82, 0.74, 0.92), smoothstep(0.22, 0.92, COLOR.r)) : COLOR.rgb;
}
