shader_type spatial;
// The Sphere's skin of LED panels: dark tiles by day, over which a display of broad bands of
// colour drifts slowly round the ball. It shows faintly in daylight and brightly at night.
uniform bool night = false;
uniform bool wet = false;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 n = normalize(local);
	float around = atan(n.z, n.x);
	float up = asin(clamp(n.y, -1.0, 1.0));
	float t = TIME * 0.04;
	// Panel joints: a fine grid of darker lines, blended away where it would shimmer.
	vec2 tiles = vec2(around * 60.0, up * 60.0);
	vec2 edge = abs(fract(tiles) - 0.5);
	float blur = clamp(max(fwidth(tiles.x), fwidth(tiles.y)) * 2.0 - 0.5, 0.0, 1.0);
	float joint = mix(step(0.44, max(edge.x, edge.y)), 0.2, blur);
	vec3 deep = vec3(0.08, 0.22, 0.85);
	vec3 rose = vec3(0.9, 0.25, 0.55);
	vec3 gold = vec3(1.0, 0.72, 0.22);
	float swirl = 0.5 + 0.5 * sin(around * 2.0 + up * 3.0 + t * TAU);
	float band = 0.5 + 0.5 * sin(up * 5.0 - t * TAU * 0.7 + sin(around * 3.0) * 0.8);
	vec3 show = mix(mix(deep, rose, swirl), gold, band * band * 0.55);
	ALBEDO = mix(vec3(0.16, 0.17, 0.2), vec3(0.05), joint);
	if (wet) ALBEDO *= 0.78;
	ROUGHNESS = wet ? 0.35 : 0.6;
	EMISSION = show * (1.0 - joint * 0.7) * (night ? 1.5 : 0.35);
}
