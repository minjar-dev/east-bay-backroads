shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform float width_px = 4.0;

void fragment() {
	// Draw inside the visible silhouette only. Reverse Z decreases with distance.
	vec2 step_uv = vec2(width_px) / VIEWPORT_SIZE;
	float depth = texture(scene_depth, SCREEN_UV).r;
	float farthest = min(
		min(texture(scene_depth, SCREEN_UV + vec2(step_uv.x, 0.0)).r,
			texture(scene_depth, SCREEN_UV - vec2(step_uv.x, 0.0)).r),
		min(texture(scene_depth, SCREEN_UV + vec2(0.0, step_uv.y)).r,
			texture(scene_depth, SCREEN_UV - vec2(0.0, step_uv.y)).r));
	float edge = smoothstep(0.035, 0.085, (depth - farthest) / max(depth, 0.000001));
	vec3 ink = vec3(0.065, 0.042, 0.105);
	ALBEDO = OUTPUT_IS_SRGB ? ink : pow(ink, vec3(2.2));
	ALPHA = edge * (1.0 - smoothstep(120.0, 300.0, -VERTEX.z));
}
