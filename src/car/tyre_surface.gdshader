shader_type spatial;

varying float axle_normal;
varying vec3 local;
void vertex() {
	local = VERTEX;
	axle_normal = abs(NORMAL.y);
}

void fragment() {
	// The cylinder axis is local Y. Only the shoulders and running surface carry scrub marks.
	float tread = 1.0 - smoothstep(0.18, 0.78, axle_normal);
	float bands = sin(UV.y * 65.0 + sin(UV.x * 31.416) * 0.8);
	float fade = 1.0 - smoothstep(0.02, 0.11, fwidth(UV.y));
	float rubber = 0.115 + tread * (0.024 + 0.016 * bands * fade);
	float radius = length(local.xz);
	float edge = smoothstep(0.326,0.353,radius);
	if (axle_normal > 0.5) {
		float angle = atan(local.z,local.x);
		float mould = 1.0-smoothstep(0.001,0.0035,min(abs(radius-0.325),abs(radius-0.246)));
		float ridge = sin(angle*132.0)*(1.0-smoothstep(0.002,0.015,fwidth(angle)));
		rubber += 0.041*mould+0.013*ridge+0.035*edge;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX*MODEL_MATRIX*vec4(local.x,0.0,local.z,0.0)).xyz*edge*1.8);
	} else {
		rubber *= 1.0-0.25*smoothstep(0.77,1.0,abs(UV.y*4.0-1.0));
	}
	ALBEDO = vec3(rubber, rubber, rubber * 1.04);
	if (!OUTPUT_IS_SRGB) { ALBEDO = pow(ALBEDO, vec3(2.2)); }
	ROUGHNESS = 0.95 - 0.12 * tread;
	SPECULAR = 0.21;
}
