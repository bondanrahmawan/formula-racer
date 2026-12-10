shader_type spatial;
// Tall building faces: the wall in its vertex colour, crossed by rows of windows a storey apart.
// UV runs in metres, x along the walls and y up from the ground; a roof has y below zero and no
// windows. UV2.x is a number of the building's own, so each lights its own windows. At night some
// windows glow; in the distance the rows blend into an even shade so they do not shimmer.
uniform bool night = false;
uniform bool wet = false;
uniform vec3 glow : source_color = vec3(1.0, 0.8, 0.52);
const float STOREY = 3.6;
const float BAY = 3.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 wall = COLOR.rgb;
	float above = UV.y;
	float storey = floor(above / STOREY);
	float bay = floor(UV.x / BAY);
	vec2 cell = vec2(fract(UV.x / BAY), fract(above / STOREY));
	float fw_x = fwidth(UV.x) / BAY;
	float fw_y = fwidth(above) / STOREY;
	float aa_x = clamp(fw_x * 0.75, 0.005, 0.14);
	float aa_y = clamp(fw_y * 0.75, 0.005, 0.14);
	float pane = smoothstep(0.14 - aa_x, 0.14 + aa_x, cell.x)
		* (1.0 - smoothstep(0.86 - aa_x, 0.86 + aa_x, cell.x))
		* smoothstep(0.30 - aa_y, 0.30 + aa_y, cell.y)
		* (1.0 - smoothstep(0.86 - aa_y, 0.86 + aa_y, cell.y));
	// The ground floor and the roof have none.
	float upper = step(STOREY, above);
	pane *= upper;
	// Rows blur smoothly into their average shade once a bay is only a few pixels across.
	float blur = smoothstep(0.18, 0.55, max(fw_x, fw_y));
	float share = mix(pane, 0.4 * upper, blur);
	// Subtle ground-contact shading on the lowest few metres of a wall.
	float base_ao = mix(0.82, 1.0, smoothstep(0.0, 4.5, max(above, 0.0)));
	vec3 glass = wall * 0.30 + vec3(0.05, 0.08, 0.12);
	ALBEDO = mix(wall * base_ao, glass, share * 0.85);
	if (wet) ALBEDO *= 0.78;
	ROUGHNESS = mix(0.85, 0.24, share);
	if (wet) ROUGHNESS *= 0.7;
	if (night) {
		float seed = hash(vec2(storey, bay) + UV2.x);
		float lit = step(0.46, seed);
		float temp_pick = hash(vec2(storey * 1.7 + 3.1, bay * 2.3 + 5.7) + UV2.x);
		vec3 warm = glow;
		vec3 cool = vec3(0.76, 0.86, 1.0);
		vec3 amber = vec3(1.0, 0.66, 0.34);
		vec3 tint = temp_pick < 0.58 ? warm : (temp_pick < 0.84 ? cool : amber);
		float level = 0.68 + 0.52 * hash(vec2(bay * 3.1, storey * 1.9) + UV2.x);
		// Slight interior vertical gradient so panes read less flat.
		float interior = mix(0.78, 1.10, smoothstep(0.30, 0.86, cell.y));
		float lit_share = mix(pane * lit * level * interior, 0.22 * upper, blur);
		vec3 emit_col = mix(tint, glow, blur * 0.7);
		EMISSION = emit_col * lit_share * 1.28;
	}
}
