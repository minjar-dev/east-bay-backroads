shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://assets/gold.gdshaderinc"

uniform vec4 gold_root : source_color = vec4(0.42, 0.25, 0.11, 1.0);
uniform vec4 gold_straw : source_color = vec4(0.90, 0.59, 0.16, 1.0);
uniform vec4 gold_tip : source_color = vec4(1.0, 0.79, 0.34, 1.0);
uniform vec4 dusk_root : source_color = vec4(0.38, 0.24, 0.13, 1.0);
uniform vec4 dusk_straw : source_color = vec4(0.80, 0.52, 0.19, 1.0);
uniform vec4 dusk_tip : source_color = vec4(0.94, 0.71, 0.35, 1.0);
uniform float fade_start = 150.0;
uniform float fade_end = 230.0;
uniform float blade_len = 0.55;
uniform float sway_speed = 1.6;
uniform float sway_amount = 0.18;
uniform vec3 camera_position = vec3(0.0);

varying vec3 world_pos;
varying float height_factor;
varying vec3 blade_normal;

void vertex() {
	blade_normal = MODELVIEW_NORMAL_MATRIX * NORMAL;
	height_factor = clamp(VERTEX.y / blade_len, 0.0, 1.0);
	// Travelling wind wave: tips sway more than roots, phased by position.
	float wave = sin(VERTEX.x * 0.9 + VERTEX.z * 0.9 + TIME * sway_speed);
	VERTEX.x += wave * sway_amount * height_factor;
	VERTEX.z += wave * sway_amount * height_factor * 0.5;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	NORMAL = normalize(blade_normal);
	vec3 root = last_light ? dusk_root.rgb : gold_root.rgb;
	vec3 straw = last_light ? dusk_straw.rgb : gold_straw.rgb;
	vec3 tip = last_light ? dusk_tip.rgb : gold_tip.rgb;
	float stem_band = smoothstep(0.17, 0.32, height_factor);
	float tip_band = smoothstep(0.62, 0.76, height_factor);
	ALBEDO = mix(mix(root, straw, stem_band), tip, tip_band) * mix(0.88, 1.07, COLOR.r);
	EMISSION = ALBEDO * mix(0.10, 0.40, stem_band);
	ALPHA = 1.0 - smoothstep(fade_start, fade_end, distance(world_pos, camera_position));
}
