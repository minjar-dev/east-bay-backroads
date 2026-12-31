shader_type spatial;
render_mode unshaded, cull_front;

#include "res://assets/cel_smoke.gdshaderinc"

varying float opacity;

void vertex() {
	opacity = INSTANCE_CUSTOM.x;
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 normal = MODELVIEW_NORMAL_MATRIX * NORMAL;
	vec2 projected = normal.xy * vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]);
	vec2 direction = projected / max(length(projected), 0.00001);
	// Match the coupe's 4 px ink, tapering small wisps and distant smoke.
	float width_px = min(4.0, 0.24 * (INSTANCE_CUSTOM.y * 8.0) * VIEWPORT_SIZE.y / max(clip.w, 0.01));
	clip.xy += direction * (2.0 * width_px / VIEWPORT_SIZE) * clip.w;
	POSITION = clip;
}

void fragment() {
	if (opacity < coverage_threshold(FRAGCOORD.xy)) {
		discard;
	}
	vec3 ink = vec3(0.065, 0.042, 0.105);
	ALBEDO = OUTPUT_IS_SRGB ? ink : pow(ink, vec3(2.2));
}
