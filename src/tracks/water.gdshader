shader_type spatial;
render_mode cull_disabled;

// Harbour water in flat facets: a grid of small waves, each face lit by its own slope,
// with Fresnel sky reflections at grazing angles.
uniform vec4 water_color : source_color = vec4(0.27, 0.50, 0.57, 1.0);
uniform vec4 sky_tint : source_color = vec4(0.62, 0.76, 0.88, 1.0);
uniform bool night = false;
uniform float height = 0.12;
// How strongly the sun glints off the water.
uniform float glint = 1.0;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(world.x * 0.45 + TIME * 1.1) + sin(world.z * 0.38 - TIME * 0.9)) * height;
}

void fragment() {
	// Each triangle's own normal, from how its surface turns across the screen, toward the eye.
	vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(facet, VERTEX) > 0.0 ? -facet : facet;
	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.5);
	vec3 deep = water_color.rgb * (night ? 0.42 : 0.76);
	vec3 reflect_col = night ? vec3(0.09, 0.13, 0.21) : sky_tint.rgb;
	ALBEDO = mix(deep, reflect_col, clamp(fresnel * 0.78, 0.0, 0.78));
	ROUGHNESS = mix(0.22, 0.08, fresnel);
	SPECULAR = mix(0.55, 0.88, fresnel) * glint;
}
