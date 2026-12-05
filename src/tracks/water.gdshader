shader_type spatial;
render_mode cull_disabled;

// Harbour water in flat facets: a grid of small waves, each face lit by its own slope.
uniform vec4 water_color : source_color = vec4(0.27, 0.50, 0.57, 1.0);
uniform float height = 0.12;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(world.x * 0.45 + TIME * 1.1) + sin(world.z * 0.38 - TIME * 0.9)) * height;
}

void fragment() {
	// Each triangle's own normal, from how its surface turns across the screen, toward the eye.
	vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(facet, VERTEX) > 0.0 ? -facet : facet;
	ALBEDO = water_color.rgb;
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
}
