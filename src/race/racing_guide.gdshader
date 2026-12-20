shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

// The racing-line guide. UV.x runs across the mark (0 left edge, 1 right edge) and UV.y along
// one 2 m step. UV2.x is 1 on braking steps, which draw a chevron pointing up-track inside the
// quad. Edges are feathered by about one and a half pixels plus a few centimetres, so the line
// stays soft at 720p without shimmering at speed.
uniform float fade_near = 45.0;
uniform float fade_far = 150.0;
uniform float feather_metres = 0.035;
uniform float width_metres = 0.42;
uniform float chevron_width_metres = 1.08;

float soft_edge(float d, float metres_per_unit) {
	// d is the distance inside the shape in shape units; fwidth keeps the ramp near 1.5 px.
	float ramp = max(fwidth(d) * 1.5, feather_metres / metres_per_unit);
	return smoothstep(0.0, ramp, d);
}

void fragment() {
	float alpha = COLOR.a;
	if (UV2.x > 0.5) {
		// Two parallel strokes meeting at the centre: inside when 0.63 <= v + 1.26|u-0.5| <= 1.
		float x = abs(UV.x - 0.5);
		float band = UV.y + 1.26 * x;
		float inside = min(min(band - 0.63, 1.0 - band), 0.5 - x);
		alpha *= soft_edge(inside, chevron_width_metres);
	} else {
		float inside = min(UV.x, 1.0 - UV.x);
		alpha *= soft_edge(inside, width_metres);
	}
	// Solid up close, gone far away, as the old pixel-alpha distance fade.
	alpha *= 1.0 - smoothstep(fade_near, fade_far, length(VERTEX));
	// Vertex colours are used as they are, as the earlier StandardMaterial did.
	ALBEDO = COLOR.rgb;
	ALPHA = alpha * 0.58;
}
