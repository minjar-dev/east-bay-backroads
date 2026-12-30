shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// Road asphalt shader with procedural edge lines and center dashes driven
// by UVs (v: 0 = left edge / 1 = right edge; u: along-track 0 -> 1).
// Lit (not unshaded) so the DirectionalLight3D sun tints the road golden.

uniform vec4 base_color : source_color = vec4(0.314, 0.224, 0.196, 1.0);   // #503932
uniform vec4 edge_color  : source_color = vec4(0.800, 0.800, 0.800, 1.0);   // edge line
uniform vec4 dash_color  : source_color = vec4(0.900, 0.900, 0.900, 1.0);   // center dash

uniform float edge_width  : hint_range(0.0, 0.05) = 0.012;   // UV units
uniform float dash_period : hint_range(0.0, 2.0) = 0.40;     // UV units (one dash+gap)
uniform float dash_length : hint_range(0.0, 1.0) = 0.25;     // UV units (on portion)
uniform float dash_amplitude : hint_range(0.0, 0.02) = 0.006;// vertical jitter (m)

void fragment() {
	vec2 uv = UV;

	// Base asphalt.
	vec4 albedo = base_color;

	// Edge lines: left (v near 0) and right (v near 1).
	float left_edge  = smoothstep(edge_width, 0.0, abs(uv.y - 0.0));
	float right_edge = smoothstep(edge_width, 0.0, abs(uv.y - 1.0));
	float edges = max(left_edge, right_edge);
	albedo = mix(albedo, edge_color, edges);

	// Center dashes: band at v near 0.5, periodic in u.
	float center_band = smoothstep(0.02, 0.0, abs(uv.y - 0.5));
	float dash_phase = mod(uv.x, dash_period);
	float dash_on = step(dash_phase, dash_length) * (1.0 - step(dash_period - dash_length, dash_phase));
	float center = center_band * dash_on;
	albedo = mix(albedo, dash_color, center);

	ALBEDO = albedo.rgb;
	METALLIC = 0.15;
	ROUGHNESS = 0.9;
}
