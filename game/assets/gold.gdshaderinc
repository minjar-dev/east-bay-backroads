uniform bool cel = true;
uniform bool last_light = false;

void light() {
	float diffuse = max(dot(NORMAL, LIGHT), 0.0);
	if (cel && last_light) {
		// A grazing sun still lights flat asphalt. Keep the unlit band indigo.
		float band = 0.5 * (step(0.12, diffuse) + step(0.36, diffuse));
		vec3 shadow = vec3(0.35, 0.30, 0.54);
		vec3 lit;
		#ifdef DRY_GRASS
		// Keep the half-lit band muted, then cut to amber on sun-facing slopes.
		lit = mix(vec3(2.52, 2.18, 0.73), vec3(5.4, 4.5, 0.24), step(0.36, diffuse));
		#else
		lit = vec3(1.50, 1.41, 0.89) + LIGHT_COLOR / PI;
		#endif
		DIFFUSE_LIGHT += mix(shadow, lit, band * ATTENUATION);
	} else if (cel) {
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
