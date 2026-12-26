shader_type spatial;

// The middle of a packed crowd: eight simple people in one mesh (dressing.gd clump_mesh()). UV.x is
// the person, UV.y the part: 0 to 0.45 up the body, 1 the face, 2 the hair or cap. Each person's
// place, height, clothes and skin are picked here, so that no two groups look the same.
uniform float bob = 0.05;
const vec3 SHIRTS[8] = vec3[](vec3(0.91, 0.87, 0.82), vec3(0.28, 0.31, 0.38), vec3(0.73, 0.30, 0.25), vec3(0.27, 0.49, 0.61),
	vec3(0.85, 0.65, 0.31), vec3(0.25, 0.49, 0.32), vec3(0.88, 0.48, 0.22), vec3(0.95, 0.94, 0.90));
const vec3 SKIN[4] = vec3[](vec3(0.87, 0.66, 0.52), vec3(0.68, 0.46, 0.34), vec3(0.53, 0.36, 0.27), vec3(0.93, 0.77, 0.64));
varying flat vec3 paint;
varying float part;

// Four numbers from 0 to 1 for one person, without the cost of a sine for each.
vec4 pick(float who, float salt) {
	vec4 p = fract(vec4(who + salt) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	p += dot(p, p.wzxy + 33.33);
	return fract((p.xxyz + p.yzzw) * p.zywx);
}

void vertex() {
	float who = float(INSTANCE_ID % 512) * 8.0 + floor(UV.x + 0.5) + floor(fract(MODEL_MATRIX[3].x) * 64.0) * 4096.0;
	vec4 looks = pick(who, 0.5);
	vec4 stance = pick(who, 97.5);
	part = UV.y;
	vec3 shirt = SHIRTS[int(looks.x * 7.99)];
	if (UV.y < 0.5) {
		paint = shirt;
	} else if (UV.y < 1.5) {
		paint = SKIN[int(looks.y * 3.99)];
	} else {
		paint = looks.z < 0.3 ? shirt : mix(vec3(0.14, 0.10, 0.08), vec3(0.50, 0.34, 0.21), looks.z);
	}
	float upper = smoothstep(0.0, 0.95, VERTEX.y);
	VERTEX.y = VERTEX.y * mix(0.9, 1.12, stance.x) + upper * max(sin(TIME * 2.3 + looks.w * 6.283), 0.0) * bob;
	VERTEX.x += (stance.y - 0.5) * 0.6 + upper * (stance.w - 0.5) * 0.11;
	VERTEX.z += (stance.z - 0.5) * 0.7;
}

void fragment() {
	vec3 tint = part < 0.12 ? vec3(0.18, 0.21, 0.26) : paint;
	if (!OUTPUT_IS_SRGB) {
		tint = pow(tint, vec3(2.2));
	}
	ALBEDO = tint;
	ROUGHNESS = 0.9;
}
