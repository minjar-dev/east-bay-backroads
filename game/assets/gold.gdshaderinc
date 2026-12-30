uniform bool cel = true;

void light() {
	float diffuse = max(dot(NORMAL, LIGHT), 0.0);
	if (cel) {
		diffuse = floor(diffuse * 2.0 + 0.5) * 0.5;
		// Keep the cool fill independent of warm sunlight and cast-shadow attenuation.
		float shade = 1.0 - smoothstep(0.0, 0.5, diffuse * ATTENUATION);
		// Compatibility multiplies the accumulated light by albedo.
		vec3 fill = mix(vec3(0.36, 0.39, 0.12), vec3(0.10, 0.055, 0.35), shade);
		DIFFUSE_LIGHT += fill + LIGHT_COLOR * ATTENUATION * diffuse / PI;
	} else {
		DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * diffuse / PI;
	}
}
