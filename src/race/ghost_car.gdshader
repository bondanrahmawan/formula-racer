shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_back, shadows_disabled;

// The Time Trial ghost: a bright rim where the body turns away from the camera and a clearer
// middle, so its outline reads against the road while the road shows through it. alpha is the
// ghost's overall strength, which falls as the player's car comes close.
uniform vec3 tint : source_color = vec3(0.8, 0.9, 1.0);
uniform float alpha = 0.42;
uniform float rim_power = 2.8;

void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - facing, rim_power);
	ALBEDO = tint * 0.55;
	EMISSION = tint * (0.22 + 1.0 * rim);
	ROUGHNESS = 0.4;
	ALPHA = clamp(alpha * (0.45 + 1.2 * rim), 0.0, 1.0);
}
