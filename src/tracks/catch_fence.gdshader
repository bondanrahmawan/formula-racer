shader_type spatial;
render_mode cull_disabled, depth_draw_never;

// Chain-link catch fence. UV is metres: x along the fence, y up from the wall top.
uniform vec4 wire_color : source_color = vec4(0.36, 0.38, 0.40, 1.0);
// Diamond mesh pitch and wire thickness, in metres.
uniform float pitch = 0.11;
uniform float wire = 0.006;

// Coverage of one family of parallel wires: sharp up close, fading to its average share of the
// panel once a wire is thinner than a pixel, so the mesh never shimmers at speed.
float wires(float coordinate, float width) {
	float pixel = fwidth(coordinate);
	float distance_to_wire = abs(fract(coordinate) - 0.5);
	float sharp = clamp((width - (0.5 - distance_to_wire)) / max(pixel, 0.0001) + 0.5, 0.0, 1.0);
	return mix(sharp, min(2.0 * width, 1.0), smoothstep(0.25, 0.9, pixel / max(2.0 * width, 0.0001)));
}

void fragment() {
	float width = wire / pitch;
	float a = wires((UV.x + UV.y) / pitch, width);
	float b = wires((UV.x - UV.y) / pitch, width);
	// Tension cables every metre up the panel, and along its top.
	float cables = wires(UV.y, 0.018);
	// Wire ties secure the mesh to the horizontal cables.
	float dist = abs(fract(UV.y+0.5)-0.5);
	float tie = wires(UV.x/0.48,0.025)*(1.0-smoothstep(0.04,0.07,dist));
	tie *= 1.0-smoothstep(0.025,0.14,fwidth(UV.x));
	float mesh = 1.0 - (1.0 - a) * (1.0 - b) * (1.0 - cables)*(1.0-tie);
	ALBEDO = wire_color.rgb * (1.0 + tie*0.33);
	METALLIC = 0.6;
	ROUGHNESS = 0.55;
	ALPHA = clamp(mesh * 0.95 + 0.05, 0.0, 1.0);
}
