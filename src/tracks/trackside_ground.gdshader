shader_type spatial;
render_mode cull_disabled;

uniform vec4 ground_color : source_color;
uniform bool wet;
varying vec2 ground_metres;

void vertex() {
	ground_metres = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash_cell(vec2 cell) {
	vec3 h = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float mottling(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash_cell(cell), hash_cell(cell + vec2(1, 0)), f.x),
	           mix(hash_cell(cell + vec2(0, 1)), hash_cell(cell + 1.0), f.x), f.y);
}

void fragment() {
	vec2 cover_uv = ground_metres * 0.086;
	float cover_width = max(fwidth(cover_uv.x), fwidth(cover_uv.y));
	float cover = mix(mottling(cover_uv), 0.5, smoothstep(0.35, 1.0, cover_width));
	vec2 grain_uv = ground_metres * vec2(2.8, 3.3);
	float footprint = max(fwidth(grain_uv.x), fwidth(grain_uv.y));
	float grain = (mottling(grain_uv) - 0.5) * (1.0 - smoothstep(0.28, 1.0, footprint));
	vec3 tint = mix(vec3(0.86, 0.90, 0.85), vec3(1.06, 1.03, 0.98), cover);
	// Ground drawn in several colours at once (the land toward the horizon) carries them as
	// vertex colours; elsewhere they are white.
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		paint = pow(paint, vec3(2.2));
	}
	ALBEDO = ground_color.rgb * paint * tint * (1.0 + grain * 0.23) * (wet ? 0.78 : 1.0);
	ROUGHNESS = wet ? 0.79 : 0.96;
	SPECULAR = 0.17;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
