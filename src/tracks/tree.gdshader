shader_type spatial;

// Trees and bushes, coloured by their vertex and instance colours, swaying in the wind: the
// crown moves more than the foot, each tree a little out of step with its neighbours.
uniform bool wet;
// Sway in shares of the tree's width at its top.
uniform float sway = 0.03;
varying float crown_y;

void vertex() {
	vec3 rooted = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float phase = rooted.x * 0.11 + rooted.z * 0.07;
	float bend = VERTEX.y * VERTEX.y;
	crown_y = clamp(VERTEX.y, 0.0, 1.0);
	VERTEX.x += sin(TIME * 1.4 + phase) * sway * bend;
	VERTEX.z += sin(TIME * 1.1 + phase * 1.3) * sway * 0.7 * bend;
}

void fragment() {
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		paint = pow(paint, vec3(2.2));
	}
	// Vertical ambient occlusion: cooler shaded undersides, warmer sunlit crown tips.
	vec3 height_shade = mix(vec3(0.74, 0.79, 0.84), vec3(1.08, 1.06, 0.97), smoothstep(0.15, 0.92, crown_y));
	ALBEDO = paint * height_shade * (wet ? 0.78 : 1.0);
	ROUGHNESS = wet ? 0.6 : 0.87;
}
