shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://assets/gold.gdshaderinc"

uniform vec4 base_color : source_color;

void fragment() {
	float d = abs(UV.y - 0.5);
	float aa = max(fwidth(d), 0.0001);
	float edge = 1.0 - smoothstep(0.009, 0.009 + aa, abs(d - 0.466));
	float paint = 1.0 - smoothstep(0.008, 0.008 + aa, abs(d - 0.018));
	vec3 white = last_light ? vec3(0.55, 0.53, 0.63) : vec3(0.94, 0.90, 0.79);
	vec3 yellow = last_light ? vec3(0.74, 0.51, 0.17) : vec3(1.0, 0.72, 0.19);
	ALBEDO = mix(mix(base_color.rgb, white, edge), yellow, paint);
}
