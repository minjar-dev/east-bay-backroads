shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// Terrain shader: dry-grass base with slope-based rock tint.
// Steeper slopes (normal.y small) blend toward dry earth; flat ground (normal.y
// near 1) stays grass. Lit (not unshaded) so the DirectionalLight3D sun tints
// the terrain golden.

uniform vec4 grass_color : source_color = vec4(0.922, 0.639, 0.278, 1.0);   // #EBA347
uniform vec4 rock_color  : source_color = vec4(0.357, 0.290, 0.212, 1.0);   // #5B4A36

uniform float rock_strength : hint_range(0.0, 2.0) = 1.0;   // how aggressively slope tints to rock

void fragment() {
	vec4 albedo = grass_color;

	// Slope from normal: normal.y = cos(slope), so 1 = flat, 0 = vertical.
	float slope = 1.0 - clamp(NORMAL.y, 0.0, 1.0);
	float rock_factor = clamp(slope * rock_strength, 0.0, 1.0);
	albedo = mix(albedo, rock_color, rock_factor);

	ALBEDO = albedo.rgb;
	METALLIC = 0.05;
	ROUGHNESS = 1.0;
}
