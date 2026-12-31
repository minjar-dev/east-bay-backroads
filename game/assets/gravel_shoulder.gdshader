shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://assets/gold.gdshaderinc"

uniform vec4 gold_gravel : source_color = vec4(0.66, 0.49, 0.34, 1.0);
uniform vec4 dusk_gravel : source_color = vec4(0.50, 0.33, 0.27, 1.0);
uniform float route_length;
varying vec2 ground;

float grain(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.11369, 0.13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 gravel = ground * 14.0;
	float detail = 1.0 - smoothstep(0.30, 1.0, length(fwidth(gravel)));
	float stone = grain(floor(gravel));
	vec2 chip_center = vec2(0.35 + 0.27 * stone, 0.34 + 0.29 * fract(stone * 3.7));
	float chip = 1.0 - smoothstep(0.16, 0.43, length(fract(gravel) - chip_center));
	float tone = 1.0 + (stone - 0.5) * (0.07 + 0.38 * chip) * detail;
	vec3 gravel_color = last_light ? dusk_gravel.rgb : gold_gravel.rgb;
	ALBEDO = gravel_color * tone;

	// Keep the asphalt seam covered and break up the gravel edge where the
	// apron follows the terrain. Feather toward grass and the route ends.
	float edge = UV.y + (grain(floor(ground * 1.8)) - 0.5) * 0.12 * detail;
	float outer_blend = 1.0 - smoothstep(0.48, 0.94, edge);
	float end_distance = min(UV.x, route_length - UV.x);
	float end_blend = smoothstep(0.0, 5.0, end_distance);
	ALPHA = outer_blend * mix(1.0, end_blend, smoothstep(0.25, 0.65, UV.y));
	if (UV.y < 0.0) {
		ALPHA = 1.0 - smoothstep(0.48, 0.94, -UV.y);
	}
}
