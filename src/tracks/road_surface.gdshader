shader_type spatial;
render_mode cull_disabled;

// Water on the road, 0 dry to 1 standing water, away from the rubbered line and on it.
uniform float wetness = 0.0;
uniform float line_wetness = 0.0;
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
	// The line dries first: within about 1.5 m of it the road shows the line's water.
	float water = mix(line_wetness, wetness, smoothstep(1.5, 4.0, distance_to_line));
	float sheen = smoothstep(0.05, 0.6, water) * (0.85 + 0.3 * variation);
	sheen = clamp(sheen, 0.0, 1.0);
	ALBEDO = paint * (0.96 + 0.08 * variation) * (1.0 - rubber) * mix(1.0, 0.78, sheen);
	ROUGHNESS = mix(0.88 - rubber * 0.19, mix(0.13, 0.33, variation), sheen);
	SPECULAR = mix(0.33, 0.78, sheen);
}
