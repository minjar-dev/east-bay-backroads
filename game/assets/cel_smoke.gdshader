shader_type spatial;
render_mode unshaded, cull_back;

#include "res://assets/cel_smoke.gdshaderinc"

varying float opacity;
varying flat float gravel_dust;
varying vec3 world_normal;

void vertex() {
	opacity = INSTANCE_CUSTOM.x;
	gravel_dust = INSTANCE_CUSTOM.z;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	if (opacity < coverage_threshold(FRAGCOORD.xy)) {
		discard;
	}
	float shade = dot(normalize(world_normal), normalize(vec3(-0.45, 0.84, 0.30)));
	vec3 color = vec3(0.62, 0.53, 0.76);
	if (shade > -0.18) {
		color = vec3(0.84, 0.78, 0.93);
	}
	if (shade > 0.34) {
		color = vec3(1.0, 0.98, 0.96);
	}
	color *= mix(vec3(1.0), vec3(1.0, 0.85, 0.64), gravel_dust);
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color, vec3(2.2));
}
