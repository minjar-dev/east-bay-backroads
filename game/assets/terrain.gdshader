shader_type spatial;
render_mode cull_disabled, specular_disabled;
#define DRY_GRASS
#include "res://assets/gold.gdshaderinc"

uniform vec4 grass_color : source_color;
uniform vec4 rock_color : source_color;
varying float steepness;
varying vec2 field;

// Interpolated value noise in world metres keeps the grass fixed while driving.
float seed(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.11369, 0.13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float patch_value(vec2 pos) {
	vec2 i = floor(pos);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(pos));
	return mix(mix(seed(i), seed(i + vec2(1,0)), f.x),
	           mix(seed(i + vec2(0,1)), seed(i + vec2(1)), f.x), f.y);
}

void vertex() {
	field = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	steepness = 1.0 - (MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	float broad = patch_value(field * vec2(0.07, 0.16));
	float clumps = patch_value(field * vec2(0.72, 1.8));
	float straw = patch_value(field * vec2(6.0, 14.0));
	float detail = 1.0 - smoothstep(20.0, 70.0, length(VERTEX));
	float dry = broad * 0.74 + clumps * 0.26 + (straw - 0.5) * detail * 0.23;
	float rock = smoothstep(0.14, 0.38, steepness + 0.12 * (dry - 0.5));
	if (cel) {
		rock = floor(rock * 3.0 + 0.5) / 3.0;
		dry = floor(dry * 5.0) / 5.0;
	}
	vec3 grass = grass_color.rgb * mix(vec3(0.85, 0.85, 0.91), vec3(1.07, 1.15, 1.45), dry);
	ALBEDO = mix(grass, rock_color.rgb, rock);
}
