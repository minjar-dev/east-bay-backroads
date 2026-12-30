shader_type sky;

// Angular layers wrap at the azimuth seam. Each bank has a long flat base,
// scalloped tops and a narrow sunlit rim.
float bank(float angle, float height, float count, float thickness) {
	float x = angle * count;
	float envelope = cos(x + 0.6 * sin(angle * 3.0));
	float lobes = sqrt(abs(sin(5.0 * x + sin(3.0 * x)))) + 0.32 * abs(sin(17.0 * x));
	float top = envelope + lobes * 0.52 - 0.76;
	float base = -0.13 * envelope + 0.04 * sin(7.0 * x);
	float y = height / thickness;
	return min(top - y, y - base) * thickness;
}

void sky() {
	float h = EYEDIR.y;
	float angle = atan(EYEDIR.z, EYEDIR.x);
	// Concentrate the sunset bands in the lowest 30 degrees of the sky.
	float t = clamp(h * 2.0, 0.0, 1.0);
	t = mix(t, floor(t * 10.0) * 0.1, 0.42);
	vec3 glow = vec3(1.0, 0.577, 0.431);
	vec3 rose = vec3(0.967, 0.354, 0.561);
	vec3 violet = vec3(0.329, 0.278, 0.541);
	vec3 sky_color = mix(glow, rose, smoothstep(0.10, 0.49, t));
	sky_color = mix(sky_color, violet, smoothstep(0.34, 0.88, t));
	sky_color = mix(vec3(0.68, 0.51, 0.67), sky_color, smoothstep(-0.09, 0.02, h));

	float sweep = h - 0.052 * sin(3.0 * angle + 1.6);
	float low = bank(angle + 0.51, h - 0.175 - 0.017 * sin(4.0 * angle), 7.0, 0.019);
	float high = bank(angle + 0.62 - sweep * 1.1, sweep - 0.185, 3.0, 0.048);
	float wisp = bank(angle - 0.07, sweep - 0.169, 7.0, 0.011);
	float trail = bank(angle + 0.67, sweep - 0.251, 5.0, 0.016);
	float edge = max(max(high, trail), max(low, wisp));
	vec3 cloud = mix(vec3(0.81, 0.32, 0.52), vec3(0.46, 0.22, 0.49), smoothstep(0.13, 0.29, h));
	cloud = mix(vec3(1.0, 0.47, 0.48), cloud, smoothstep(0.001, 0.004, edge));
	COLOR = mix(sky_color, cloud, smoothstep(-0.001, 0.001, edge));
}
