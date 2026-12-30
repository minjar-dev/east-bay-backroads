shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

# Cel/toon shader: banded diffuse lighting + outline edges.
# Banded diffuse quantizes N dot L into steps for a cartoon look.
# Outlines: road edge lines from UV (v near 0/1), car silhouette from rim.

uniform vec4 base_color : source_color = vec4(0.314, 0.224, 0.196, 1.0);   # #503932
uniform vec4 outline_color : source_color = vec4(0.100, 0.100, 0.100, 1.0); # dark outline
uniform int band_count : hint_range(2, 16) = 6;                            # number of diffuse bands
uniform float outline_width : hint_range(0.0, 0.1) = 0.02;                 # UV width for road edges
uniform float rim_strength : hint_range(0.0, 2.0) = 1.5;                   # silhouette rim intensity

void fragment() {
	vec4 albedo = base_color;

	# Banded diffuse: quantize N dot L into discrete steps.
	vec3 light = normalize(light_vector);
	float ndl = dot(NORMAL, light);
	float band = floor(ndl * band_count + band_count) / band_count;
	float level = clamp(band, 0.0, 1.0);
	vec3 diffuse = light_color * level * albedo.rgb;

	# Outline detection.
	float outline = 0.0;

	# Road edges: UV.y near 0 (left edge) or 1 (right edge).
	float left_edge = smoothstep(outline_width, 0.0, abs(UV.y - 0.0));
	float right_edge = smoothstep(outline_width, 0.0, abs(UV.y - 1.0));
	float edge_outline = max(left_edge, right_edge);
	outline = max(outline, edge_outline);

	# Car silhouette: rim lighting based on view direction.
	float ndv = dot(NORMAL, -VIEW);
	float rim = 1.0 - abs(ndv);
	outline = max(outline, smoothstep(0.5, 0.5 + rim_strength * 0.1, rim));

	# Mix outline color where outline is strong.
	albedo = mix(albedo, outline_color, outline);

	ALBEDO = diffuse * albedo.rgb;
	METALLIC = 0.1;
	ROUGHNESS = 0.9;
}
