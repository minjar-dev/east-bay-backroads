uniform bool cel = true;

void light() {
	float diffuse = max(dot(NORMAL, LIGHT), 0.0);
	if (cel) {
		diffuse = floor(diffuse * 4.0 + 0.5) * 0.25;
	}
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * diffuse / PI;
}
