shader_type spatial;

// Trees and bushes, coloured by their vertex and instance colours, swaying in the wind: the
// crown moves more than the foot, each tree a little out of step with its neighbours.
uniform bool wet;
uniform float clear_day = 0.0;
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
	// Apply only to foliage, leaving bark, dry scrub and pale trunks alone.
	float leaf = smoothstep(0.0, 0.09, paint.g - max(paint.r, paint.b));
	paint *= mix(vec3(1.0), vec3(0.86, 0.98, 0.86), clear_day * leaf);
	ALBEDO = paint * height_shade * (wet ? 0.78 : 1.0);
	SPECULAR = 0.5 - 0.24 * clear_day * leaf;
	ROUGHNESS = wet ? 0.6 : 0.87;
}
