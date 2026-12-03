shader_type spatial;
render_mode cull_disabled;

uniform bool wet;
uniform bool kerb;

// Smooth metre-scale variation stays legible at speed without a large road texture.
float noise2(vec2 p) {
	vec2 cell = mod(floor(p), 127.0);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 seeds = vec4(dot(cell, vec2(23.13, 17.37))) + vec4(0.0, 23.13, 17.37, 40.5);
	vec4 h = fract(sin(seeds) * 9173.43);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	float variation = noise2(UV * vec2(0.8, 0.16));
	float detail = noise2(UV * vec2(5.0, 1.6));
	float distance_to_line = abs(UV.x - UV2.x);
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		paint = pow(paint, vec3(2.2));
	}
	float rubber;
	if (kerb) {
		float contact = 1.0 - smoothstep(1.0, 5.5, distance_to_line);
		float scuff = smoothstep(0.42, 0.76, detail * 0.65 + variation * 0.35);
		rubber = scuff * (0.10 + 0.68 * contact);
	} else {
		float width = 1.35 + variation * 0.75;
		float band = 1.0 - smoothstep(0.55, width, distance_to_line);
		float wheel_paths = 1.0 - smoothstep(0.09, 0.55, abs(distance_to_line - 0.78));
		rubber = UV2.y * (0.27 * band + 0.18 * wheel_paths) * (0.74 + 0.42 * detail);
	}
	ALBEDO = paint * (0.96 + 0.08 * variation) * (1.0 - rubber) * (wet ? 0.78 : 1.0);
	ROUGHNESS = wet ? mix(0.13, 0.33, variation) : 0.88 - rubber * 0.19;
	SPECULAR = wet ? 0.78 : 0.33;
}
