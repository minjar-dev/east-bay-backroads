shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://assets/gold.gdshaderinc"

uniform bool dry_grass = false;
varying vec3 blade_normal;

void vertex() {
	blade_normal = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	if (dry_grass) {
		// Shade both faces with the same upward-biased blade normal.
		NORMAL = normalize(blade_normal);
		ALBEDO = COLOR.rgb * (last_light ? vec3(0.92, 0.79, 0.63) : vec3(1.0));
		EMISSION = ALBEDO * mix(0.10, 0.42, smoothstep(0.34, 0.86, COLOR.r));
	} else {
		ALBEDO = last_light ? COLOR.rgb * mix(vec3(0.286, 0.313, 1.269),
			vec3(0.82, 0.74, 0.92), smoothstep(0.22, 0.92, COLOR.r)) : COLOR.rgb;
	}
}
