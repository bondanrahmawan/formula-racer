shader_type spatial;
render_mode cull_disabled;
// A steel gridshell of diamond-shaped glass panels over a building, as over the W Hotel at Yas
// Marina: pale steel and grey glass by day; at night its lights wash slow bands of colour across
// it. Positions are in metres from the shell's centre.
uniform bool night = false;
uniform bool wet = false;
const float PANEL = 4.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = (local.xz + vec2(0.0, local.y * 0.6)) / PANEL;
	vec2 diamond = vec2(p.x + p.y, p.x - p.y);
	vec2 edge = abs(fract(diamond) - 0.5);
	// The frame blends into an even shade once a panel is only a few pixels across.
	float blur = clamp(max(fwidth(diamond.x), fwidth(diamond.y)) * 2.0 - 0.5, 0.0, 1.0);
	float frame = mix(step(0.4, max(edge.x, edge.y)), 0.35, blur);
	vec3 steel = vec3(0.86, 0.88, 0.9);
	vec3 glass = vec3(0.42, 0.5, 0.56);
	ALBEDO = mix(glass, steel, frame);
	if (wet) ALBEDO *= 0.8;
	METALLIC = 0.35;
	ROUGHNESS = wet ? 0.25 : 0.45;
	if (night) {
		float t = TIME * 0.05;
		vec3 show = 0.5 + 0.5 * cos(TAU * (vec3(0.0, 0.33, 0.67) + t + local.x * 0.004 + local.y * 0.012));
		EMISSION = show * (1.0 - frame * 0.6) * 1.4;
	}
}
