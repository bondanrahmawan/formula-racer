shader_type spatial;

// Spectators and flags, coloured by their instance. A spectator bobs as if on tiptoe, and the
// part of its mesh marked in UV is its head, in one of a few skin tones. A flag (one box, held at
// its -X end) waves along its length.
uniform bool flag;
// Bob height and wave depth in metres.
uniform float bob = 0.05;
uniform float wave = 0.12;
const vec3 SKIN[4] = vec3[](vec3(0.87, 0.66, 0.52), vec3(0.68, 0.46, 0.34), vec3(0.53, 0.36, 0.27), vec3(0.93, 0.77, 0.64));
varying float head;
varying flat int tone;

void vertex() {
	float phase = float(INSTANCE_ID) * 1.73;
	head = UV.y;
	tone = INSTANCE_ID % 4;
	if (flag) {
		float reach = VERTEX.x + 0.5;
		VERTEX.z += sin(TIME * 5.0 + phase - reach * 4.0) * wave * reach / length(MODEL_MATRIX[2].xyz);
	} else {
		VERTEX.y += max(sin(TIME * 2.3 + phase), 0.0) * bob / length(MODEL_MATRIX[1].xyz);
	}
}

void fragment() {
	vec3 paint = head > 0.5 ? SKIN[tone] : COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		paint = pow(paint, vec3(2.2));
	}
	ALBEDO = paint;
	ROUGHNESS = 0.9;
}
