shader_type spatial;
render_mode cull_disabled;
#include "res://src/tracks/circuit_light.gdshaderinc"

uniform vec4 ground_color : source_color;
uniform bool wet;
// Barcelona terrain only. One filtered mask on the original triangles, including
// the bank strips. Retain the trackside grass, weather and cloud treatment.
uniform sampler2D access_mask : filter_linear_mipmap, repeat_disable;
uniform float plan_scale;
// Cloud shadows drifting over the ground: how much they darken it, and their drift in m/s.
uniform float cloud_shadow = 0.0;
uniform vec2 cloud_drift = vec2(3.0, 1.0);
varying vec2 ground_metres;
varying float level;

varying vec3 access_uv;
varying float macro;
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

// A smooth value cut into a few flat steps, with each step's edge one pixel soft.
float stepped(float value, float steps) {
	float q = value * steps;
	float edge = fwidth(q);
	return (floor(q) + smoothstep(1.0 - edge, 1.0, fract(q))) / steps;
}

// Share of light the clouds take at this point, 0 in the sun.
float cloud_cover_at(vec2 metres) {
	vec2 p = (metres - cloud_drift * TIME) * 0.0045;
	float n = 0.65 * mottling(p) + 0.35 * mottling(p * 2.3 + 7.1);
	return smoothstep(0.56, 0.68, n);
}

void vertex() {
	ground_metres = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	level = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	// The 83 m colour variation and edge blend are broad relative to the
	// 9 m grid. Evaluate them once per vertex, including in the aerial view.
	macro = mottling(ground_metres * 0.012 + vec2(3.7, 1.9));
	vec2 edge = vec2(621., 937.) - abs(ground_metres - vec2(144., -203.));
	access_uv.z = smoothstep(0., 55., min(edge.x, edge.y));
	access_uv.xy = (ground_metres / plan_scale + vec2(500., 1200.)) / vec2(textureSize(access_mask, 0));
}

void fragment() {
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		paint = pow(paint, vec3(2.2));
	}
	vec3 tint;
	float grain;
	// Patches of grass in a few flat shades, tens of metres across, plus broad macro variation.
	vec2 cover_uv = ground_metres * 0.05;
	float cover = stepped(mottling(cover_uv) * 0.7 + mottling(cover_uv * 2.7) * 0.3, 4.0);
	tint = mix(vec3(0.88, 0.91, 0.86), vec3(1.05, 1.03, 0.97), cover);
	tint *= mix(vec3(0.93, 0.95, 0.90), vec3(1.06, 1.02, 0.94), smoothstep(0.25, 0.78, macro));
	vec2 grain_uv = ground_metres * vec2(2.8, 3.3);
	float footprint = max(fwidth(grain_uv.x), fwidth(grain_uv.y));
	if (footprint < 1.0) {
		grain = (mottling(grain_uv) - 0.5) * (1.0 - smoothstep(0.28, 1.0, footprint)) * 0.5;
	} else {
		grain = 0.0;
	}
	// Slopes take a darker, browner green than level ground.
	float slope = 1.0 - smoothstep(0.75, 0.96, level);
	tint *= mix(vec3(1.0), vec3(0.80, 0.80, 0.70), slope);
	float shade = cloud_shadow > 0.001 ? (1.0 - cloud_shadow * cloud_cover_at(ground_metres)) : 1.0;
	float coverage = texture(access_mask, access_uv.xy).r * access_uv.z;
	vec3 asphalt = vec3(0.285, 0.296, 0.318);
	if (!OUTPUT_IS_SRGB) {
		asphalt = pow(asphalt, vec3(2.2));
	}
	float bounce;
	vec4 shade_sample = shade_bounds.z != 0.0 ? texture(shade_map, (ground_metres - shade_bounds.xy) * shade_bounds.zw, 0.55) : vec4(0.0, 0.0, 0.0, 1.0);
	vec3 surface = asphalt;
	if (coverage < 0.999) {
		vec3 grass = turf_color_alpha(ground_color.rgb, shade_sample.a, macro, grain) * paint * ground_detail(ground_metres, ground_color.rgb, slope, macro, false);
		surface = mix(grass, asphalt, coverage);
	}
	ALBEDO = local_light_mask(ground_metres, shade_sample.rgb, bounce) * surface * tint * (1.0 + grain * 0.23) * shade * (wet ? 0.78 : 1.0);
	EMISSION = ALBEDO * (vec3(0.16,0.15,0.13) * bounce + shade_fill(shade_sample.rgb));
	ROUGHNESS = wet ? 0.79 : 0.96;
	SPECULAR = 0.17;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
