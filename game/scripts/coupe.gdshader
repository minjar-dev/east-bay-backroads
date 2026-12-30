shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool last_light = false;
varying vec3 world_normal;
void vertex(){
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
	vec3 n = normalize(world_normal);
	float d = dot(n, normalize(vec3(-0.55,0.78,-0.32)));
	float level = d > 0.68 ? 1.15 : (d > 0.20 ? 0.93 : (d > -0.30 ? 0.73 : 0.51));
	vec3 rgb = COLOR.rgb * level + vec3(0.016,0.018,0.045)*(1.15-level);
	if (last_light) {
		// Reflected sky on the roof, cool fill on the rear and wheels.
		vec3 tint = mix(vec3(0.68, 0.53, 0.81), vec3(1.0, 0.83, 0.80), step(0.70, n.y));
		rgb = rgb * tint + vec3(0.05, 0.028, 0.095) * level;
	}
	ALBEDO = OUTPUT_IS_SRGB ? rgb : pow(rgb,vec3(2.2));
}
