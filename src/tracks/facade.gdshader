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
	float pane = step(0.14, cell.x) * step(cell.x, 0.86) * step(0.3, cell.y) * step(cell.y, 0.86);
	// The ground floor and the roof have none.
	pane *= step(STOREY, above);
	// Rows blur into their average shade once a bay is only a few pixels across.
	float blur = clamp(max(fwidth(UV.x) / BAY, fwidth(above) / STOREY) * 3.0 - 0.5, 0.0, 1.0);
	float share = mix(pane, 0.4 * step(STOREY, above), blur);
	vec3 glass = wall * 0.35 + vec3(0.04, 0.06, 0.08);
	ALBEDO = mix(wall, glass, share * 0.85);
	if (wet) ALBEDO *= 0.78;
	ROUGHNESS = mix(0.85, 0.3, share);
	if (wet) ROUGHNESS *= 0.7;
	if (night) {
		float lit = step(0.48, hash(vec2(storey, bay) + UV2.x));
		float lit_share = mix(pane * lit, 0.2 * step(STOREY, above), blur);
		EMISSION = glow * lit_share * 1.1;
	}
}
