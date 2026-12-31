float coverage_threshold(vec2 pixel) {
	// Ranked 4×4 screen-door coverage keeps the fill and hull in the depth pass.
	vec2 cell = mod(floor(pixel), 4.0);
	vec2 lo = mod(cell, 2.0);
	vec2 hi = floor(cell / 2.0);
	float inner = 2.0 * mod(lo.x + lo.y, 2.0) + lo.y;
	float outer = 2.0 * mod(hi.x + hi.y, 2.0) + hi.y;
	return (4.0 * inner + outer + 0.5) / 16.0;
}
