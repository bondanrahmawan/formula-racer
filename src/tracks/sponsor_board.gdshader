shader_type spatial;
render_mode cull_back;

// Clean low-poly flat-vector F1 trackside hoarding shader.
// Uses instance COLOR as primary brand colour and INSTANCE_ID to choose among 6 bold
// geometric motorsport layouts (chevrons, split bands, timing blocks, diagonal slash).
uniform bool wet = false;
uniform bool ultra_detail = false;
varying flat int style_id;
varying vec2 board_uv;

void vertex() {
	style_id = INSTANCE_ID % 6;
	// BoxMesh side faces have UV in [0,1]; map cleanly across the long hoarding face.
	board_uv = UV;
}

float aa_step(float edge, float x) {
	float w = max(fwidth(x), 0.002);
	return smoothstep(edge - w, edge + w, x);
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		base = pow(base, vec3(2.2));
	}
	float lum = dot(base, vec3(0.299, 0.587, 0.114));
	vec3 ink = lum > 0.42 ? vec3(0.08, 0.09, 0.11) : vec3(0.95, 0.94, 0.90);
	vec3 accent = lum > 0.42 ? vec3(0.78, 0.14, 0.16) : vec3(0.95, 0.76, 0.18);

	vec2 uv = board_uv;
	float u = uv.x;
	float v = uv.y;

	// Crisp top & bottom trim border.
	float border = max(1.0 - aa_step(0.07, v), aa_step(0.93, v));
	// Graphic pattern in the middle band (v in 0.18..0.82).
	float mid = aa_step(0.22, v) * (1.0 - aa_step(0.78, v));
	float pattern = 0.0;
	float accent_mask = 0.0;

	if (style_id == 0) {
		// Repeating racing chevrons + wordmark bar.
		float chev = fract(u * 4.0 + abs(v - 0.5) * 1.4);
		accent_mask = mid * (1.0 - aa_step(0.26, chev));
		pattern = mid * aa_step(0.36, chev) * (1.0 - aa_step(0.84, chev)) * aa_step(0.35, v) * (1.0 - aa_step(0.65, v));
	} else if (style_id == 1) {
		// Split diagonal sash + segmented letter blocks.
		float diag = fract(u * 3.0 - v * 0.65);
		accent_mask = 1.0 - aa_step(0.22, diag);
		float blocks = aa_step(0.18, fract(u * 14.0)) * (1.0 - aa_step(0.82, fract(u * 14.0)));
		pattern = mid * blocks * aa_step(0.34, v) * (1.0 - aa_step(0.66, v)) * (1.0 - accent_mask);
	} else if (style_id == 2) {
		// Bold horizontal motorsport twin-stripe + central emblem blocks.
		float bar = aa_step(0.36, v) * (1.0 - aa_step(0.64, v));
		float seg = aa_step(0.10, fract(u * 6.0)) * (1.0 - aa_step(0.88, fract(u * 6.0)));
		pattern = bar * seg;
		accent_mask = aa_step(0.70, v) * (1.0 - aa_step(0.82, v));
	} else if (style_id == 3) {
		// Timing-brand style: crisp alternating dark/light panels with thin inner bars.
		float panel = aa_step(0.50, fract(u * 2.0));
		accent_mask = panel * (1.0 - border);
		float glyph = aa_step(0.22, fract(u * 12.0)) * (1.0 - aa_step(0.76, fract(u * 12.0)));
		pattern = mid * glyph * aa_step(0.36, v) * (1.0 - aa_step(0.64, v));
	} else if (style_id == 4) {
		// Speed-line wedge graphic.
		float wedge = aa_step(0.15, fract(u * 5.0 + v * 0.4)) * (1.0 - aa_step(0.45, fract(u * 5.0 + v * 0.4)));
		accent_mask = mid * wedge;
		pattern = aa_step(0.40, v) * (1.0 - aa_step(0.60, v)) * aa_step(0.55, fract(u * 5.0)) * (1.0 - aa_step(0.92, fract(u * 5.0)));
	} else {
		// Clean typographic-bar rhythm with vertical divider ticks.
		float tick = 1.0 - aa_step(0.06, fract(u * 4.0));
		accent_mask = tick * (1.0 - border);
		float word = aa_step(0.14, fract(u * 16.0)) * (1.0 - aa_step(0.82, fract(u * 16.0)));
		pattern = mid * word * aa_step(0.33, v) * (1.0 - aa_step(0.67, v)) * (1.0 - tick);
	}

	vec3 col = mix(base, accent, accent_mask * 0.88);
	col = mix(col, ink, pattern * 0.92);
	col = mix(col, ink, border * 0.65);
	// Ground-contact darkening along the bottom edge of the hoarding.
	col *= mix(0.76, 1.0, smoothstep(0.0, 0.28, v));
	if (ultra_detail) {
		col = mix(col,vec3(0.58,0.57,0.54),0.045+0.05*v);
		col *= 0.83+0.15*smoothstep(0.0,0.36,v);
	}
	ALBEDO = col * (wet ? 0.80 : 1.0);
	ROUGHNESS = wet ? 0.24 : 0.48;
	SPECULAR = 0.45;
}
