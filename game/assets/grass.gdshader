shader_type spatial;
render_mode cull_disabled;

uniform bool cel = true;
uniform bool last_light = false;
uniform vec4 grass_color : source_color = vec4(0.922, 0.639, 0.278, 1.0);
uniform float fade_start = 150.0;
uniform float fade_end = 230.0;
uniform float blade_len = 0.55;
uniform float sway_speed = 1.6;
uniform float sway_amount = 0.18;
uniform vec3 camera_position = vec3(0.0, 0.0, 0.0);

varying vec3 world_pos;
varying float height_factor;

void vertex() {
	height_factor = clamp(VERTEX.y / blade_len, 0.0, 1.0);
	// Travelling wind wave: tips sway more than roots, phased by position.
	float wave = sin(VERTEX.x * 0.9 + VERTEX.z * 0.9 + TIME * sway_speed);
	VERTEX.x += wave * sway_amount * height_factor;
	VERTEX.z += wave * sway_amount * height_factor * 0.5;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Alpha distance fade: tufts vanish beyond fade_start metres from camera.
	float dist = distance(world_pos, camera_position);
	float alpha = smoothstep(fade_end, fade_start, dist);

	vec3 albedo = COLOR.rgb;
	if (last_light) {
		// Shift toward dusk grass (#604054).
		albedo = mix(albedo, vec3(0.376, 0.251, 0.333), 0.55);
	}
	if (cel) {
		albedo = floor(albedo * 3.0 + 0.5) / 3.0;
	}

	ALBEDO = albedo;
	ALPHA = grass_color.a * alpha;
}
