shader_type spatial;

varying float axle_normal;
void vertex() { axle_normal = abs(NORMAL.y); }

void fragment() {
	// The cylinder axis is local Y. Only the shoulders and running surface carry scrub marks.
	float tread = 1.0 - smoothstep(0.18, 0.78, axle_normal);
	float bands = sin(UV.y * 65.0 + sin(UV.x * 31.416) * 0.8);
	float fade = 1.0 - smoothstep(0.02, 0.11, fwidth(UV.y));
	float rubber = 0.115 + tread * (0.024 + 0.016 * bands * fade);
	ALBEDO = vec3(rubber, rubber, rubber * 1.04);
	if (!OUTPUT_IS_SRGB) { ALBEDO = pow(ALBEDO, vec3(2.2)); }
	ROUGHNESS = 0.95 - 0.12 * tread;
	SPECULAR = 0.21;
}
