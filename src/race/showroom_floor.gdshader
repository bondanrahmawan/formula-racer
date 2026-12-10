shader_type spatial;

uniform vec4 epoxy : source_color = vec4(0.216, 0.239, 0.255, 1.0);
uniform vec4 inlay : source_color = vec4(0.46, 0.53, 0.55, 1.0);
varying vec2 metres;

void vertex() {
	metres = VERTEX.xz;
}

void fragment() {
	float radius = length(metres);
	float aa = max(fwidth(radius), 0.001);
	float ring = 1.0 - smoothstep(0.018, 0.018 + aa, abs(radius - 3.15));
	vec2 joint = abs(fract(metres / 2.0 + 0.5) - 0.5) * 2.0;
	float edge = min(joint.x, joint.y);
	float seam = (1.0 - smoothstep(0.0, max(fwidth(edge), 0.008), edge)) * step(3.17, radius);
	ALBEDO = mix(epoxy.rgb * (1.0 - 0.16 * seam), inlay.rgb, ring);
	ROUGHNESS = mix(0.36, 0.25, ring) + 0.12 * seam;
	METALLIC = 0.16 + 0.4 * ring;
}
