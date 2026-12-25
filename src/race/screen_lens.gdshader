shader_type canvas_item;

// Edge effects plus a translucent plume behind a wet car.
// speed: 0..1, a dark vignette that closes in a little at high speed.
// mist: 0..1, rain haze at the edges in the chase view.
// drops: 0..1, raindrops sitting on the lens at the edges in the nose view.
uniform float wake = 0.0;
uniform float airflow = 0.0;
uniform float speed = 0.0;
uniform float mist = 0.0;
uniform float drops = 0.0;
uniform float aspect = 1.7778;

float hash(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	// 0 inside an ellipse covering the middle of the screen, rising towards the corners.
	float r = length(p * vec2(0.78, 1.0));
	float edge = smoothstep(0.50, 0.98, r);
	if (edge <= 0.0 && wake <= 0.0) {
		discard;
	}
	vec4 col = vec4(0.015, 0.025, 0.03, speed * 0.42 * edge * edge);
	// Pale haze over the vignette.
	if (mist > 0.0 || wake > 0.0) {
		float plume = wake > 0.0 ? (1.0 - smoothstep(0.06, 0.54, length(p * vec2(0.86, 1.65)))) : 0.0;
		float haze = mist * 0.22 * edge + wake * 0.36 * plume;
		col.rgb = mix(col.rgb, vec3(0.78, 0.81, 0.84), haze / max(col.a + haze, 0.001));
		col.a = col.a + haze * (1.0 - col.a);
	}
	if (drops > 0.0 && edge > 0.15) {
		// One drop per cell at most, each fading in and out on its own cycle.
		vec2 grid = UV * vec2(18.0, 10.0);
		vec2 cell = floor(grid);
		vec2 f = fract(grid);
		float seed = hash(cell);
		vec2 centre = 0.25 + 0.5 * vec2(hash(cell + 7.1), hash(cell + 3.7));
		float radius = 0.12 + 0.18 * hash(cell + 1.9);
		float life = fract(TIME * (0.18 + 0.2 * seed) + seed * 13.0);
		vec2 flow = normalize(vec2(p.x * 0.6, -1.0));
		centre += flow * (life - 0.5) * 0.48 * airflow;
		radius *= 1.0 - 0.23 * airflow;
		float present = smoothstep(0.0, 0.08, life) * (1.0 - smoothstep(0.55, 1.0, life)) * step(0.45, seed);
		float d = length((f - centre) * vec2(1.8, 1.0 - 0.48 * airflow)) / radius;
		float body = 1.0 - smoothstep(0.75, 1.0, d);
		float rim = body * smoothstep(0.45, 0.95, d);
		float glint = 1.0 - smoothstep(0.0, 0.32, length((f - centre) * vec2(1.8, 1.0) / radius - vec2(-0.32, -0.36)));
		float amount = drops * present * smoothstep(0.15, 0.6, edge);
		vec3 drop_col = mix(vec3(0.70, 0.76, 0.80), vec3(0.10, 0.12, 0.14), rim * 0.8);
		drop_col = mix(drop_col, vec3(1.0), glint * 0.8);
		float drop_a = amount * (body * 0.20 + rim * 0.22 + glint * body * 0.35);
		col.rgb = mix(col.rgb, drop_col, drop_a / max(col.a + drop_a, 0.001));
		col.a = col.a + drop_a * (1.0 - col.a);
	}
	COLOR = col;
}
