shader_type spatial;
render_mode cull_disabled;
#include "res://src/tracks/circuit_light.gdshaderinc"

uniform vec4 ground_color : source_color;
uniform bool wet;
// Mown stripes across the verge, from UV.x (metres along the lap); gravel is a fine, strong grain
// in place of the patches.
uniform bool mown;
uniform bool gravel;
uniform bool dune_sand;
// The surveyed ground cover (ground_cover.gd): its colour, and in alpha whether there is any.
// cover_bounds is the picture's corner in metres and one over its size; zero where there is none.
// Dunes (dune_sand) take what grows on them from it instead (zandvoort.gd plant_picture()).
uniform sampler2D cover_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_lut : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform vec4 cover_bounds = vec4(0.0);
// Cloud shadows drifting over the ground: how much they darken it, and their drift in m/s.
uniform float cloud_shadow = 0.0;
uniform vec2 cloud_drift = vec2(3.0, 1.0);
// Grass that takes over where the ground is steep: its colour, and in alpha how much; none by default.
uniform vec4 slope_turf : source_color = vec4(0.0);
varying vec2 ground_metres;
varying float level;
varying float v_macro;
varying float v_cloud_shade;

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

// Share of light the clouds take at this point, 0 in the sun.
float cloud_cover_at(vec2 metres) {
	vec2 p = (metres - cloud_drift * TIME) * 0.0045;
	float n = 0.65 * mottling(p) + 0.35 * mottling(p * 2.3 + 7.1);
	return smoothstep(0.56, 0.68, n);
}

void vertex() {
	ground_metres = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	level = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	v_macro = mottling(ground_metres * 0.012 + vec2(3.7, 1.9));
	v_cloud_shade = cloud_shadow > 0.001 ? (1.0 - cloud_shadow * cloud_cover_at(ground_metres)) : 1.0;
}

// A smooth value cut into a few flat steps, with each step's edge one pixel soft.
float stepped(float value, float steps) {
	float q = value * steps;
	float edge = fwidth(q);
	return (floor(q) + smoothstep(1.0 - edge, 1.0, fract(q))) / steps;
}

float lut_noise(vec2 p) {
	return texture(noise_lut, p * (1.0 / 32.0)).r;
}

void fragment() {
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		paint = paint * (paint * (paint * 0.305306011 + 0.682171111) + 0.012522878);
	}
	vec3 tint;
	float grain;
	vec4 shade_sample = shade_bounds.z != 0.0 ? texture(shade_map, (ground_metres - shade_bounds.xy) * shade_bounds.zw, 0.55) : vec4(0.0, 0.0, 0.0, 1.0);
	if (gravel) {
		vec2 pebble_uv = ground_metres * 7.0;
		float footprint = max(fwidth(pebble_uv.x), fwidth(pebble_uv.y));
		if (footprint < 1.2) {
			vec2 fine = mat2(vec2(0.6,0.8),vec2(-0.8,0.6))*pebble_uv*2.4;
			// Cross two scales at different angles so stones don't line up in rows.
			float stone = lut_noise(fine);
			float facet = lut_noise(pebble_uv*4.1);
			float grit = smoothstep(0.26,0.74,stone*0.64+facet*0.36)-0.5;
			grain = grit*(1.0-smoothstep(0.10,0.36,footprint))*1.65;
			grain += (lut_noise(pebble_uv)-0.5)*(1.0-smoothstep(0.35,1.2,footprint));
		} else {
			grain = 0.0;
		}
		// Subtle raked gravel ridges along the trap.
		float rake_coord = UV.y*1.8+0.15*sin(UV.x*0.43);
		float rake_fw = fwidth(rake_coord);
		float rake_fade = 1.0 - smoothstep(0.25, 0.85, rake_fw);
		float ridge = sin(rake_coord * 6.2831853) * rake_fade;
		vec3 dpdx = dFdx(VERTEX);
		vec3 dpdy = dFdy(VERTEX);
		float drdx = dFdx(ridge);
		float drdy = dFdy(ridge);
		if (rake_fade > 0.02) {
			vec3 bump = normalize(NORMAL - (dpdx * drdx + dpdy * drdy) * 0.14);
			if (dot(bump, NORMAL) > 0.5) {
				NORMAL = bump;
			}
		}
		float fines = lut_noise(ground_metres*0.67);
		tint = mix(vec3(0.88,0.83,0.78),vec3(1.09,1.07,1.04),fines)*(1.0+ridge*0.064) * ground_color.rgb;
		if (ultra_detail) {
			grain *= 1.36;
			tint *= mix(vec3(0.74,0.71,0.67),vec3(1.05,1.04,1.01),fines);
		}
	} else {
		// Patches of grass in a few flat shades, tens of metres across, plus broad macro variation.
		vec2 cover_uv = ground_metres * 0.05;
		float cover = stepped(lut_noise(cover_uv) * 0.7 + lut_noise(cover_uv * 2.7) * 0.3, 4.0);
		float macro = v_macro;
		tint = mix(vec3(0.79, 0.82, 0.94), vec3(1.04, 0.97, 0.89), cover);
		tint *= mix(vec3(0.93, 0.95, 0.96), vec3(1.08, 1.02, 0.92), smoothstep(0.25, 0.78, macro));
		bool bare = false;
		if (dune_sand) {
			vec2 drift = vec2(ground_metres.x + ground_metres.y * 0.55, ground_metres.y);
			float sand = lut_noise(drift * vec2(0.045, 0.018)) + 0.15 * lut_noise(cover_uv * 1.7);
			tint = mix(tint, vec3(1.32, 1.21, 1.25), smoothstep(0.72, 0.95, sand)) * mix(vec3(1.0), ground_color.rgb, COLOR.a);
			bare = true;
			if (cover_bounds.z != 0.0) {
				// The picture's squares are a few metres across, so its edges are made ragged. A
				// vertex colour without alpha is paved ground and gives the whole colour.
				vec2 stray = vec2(lut_noise(ground_metres * 0.41), lut_noise(ground_metres * 0.41 + 23.7))
					+ 0.5 * vec2(lut_noise(ground_metres * 1.3 + 5.1), lut_noise(ground_metres * 1.3 + 41.3)) - 0.75;
				vec2 at = (ground_metres + stray * 5.0 - cover_bounds.xy) * cover_bounds.zw;
				vec4 laid = texture(cover_map, at);
				float strength = laid.a * COLOR.a * step(abs(at.x - 0.5), 0.5) * step(abs(at.y - 0.5), 0.5);
				tint = mix(tint, laid.rgb * mix(0.90, 1.08, macro) * mix(0.90, 1.08, cover), strength);
				bare = strength < 0.5 || laid.r > 0.40;
			}
		} else {
			tint *= turf_color_alpha(ground_color.rgb, shade_sample.a, macro, cover - 0.5);
		}
		vec2 grain_uv = ground_metres * vec2(2.8, 3.3);
		float footprint = max(fwidth(grain_uv.x), fwidth(grain_uv.y));
		if (footprint < 1.0) {
			grain = (lut_noise(grain_uv) - 0.5) * (1.0 - smoothstep(0.28, 1.0, footprint)) * 0.36;
		} else {
			grain = 0.0;
		}
		if (mown) {
			float band = UV.x / 6.8;
			float soft = fwidth(band);
			if (soft < 0.6) {
				float stripe = smoothstep(0.5 - soft, 0.5 + soft, abs(fract(band) - 0.5) * 2.0);
				tint *= mix(1.0, 1.067, smoothstep(0.20, 0.52, macro) * stripe * (1.0 - smoothstep(0.2, 0.6, soft)));
			}
		}
		// Slopes take a darker, browner green than level ground.
		float slope = 1.0 - smoothstep(0.75, 0.96, level);
		tint *= mix(vec3(1.0), vec3(0.80, 0.80, 0.70), slope);
		tint *= ground_detail(ground_metres, ground_color.rgb, slope, macro, bare);
		if (ultra_detail && !bare && ground_color.g>ground_color.r*1.015) {
			// Worn soil around foundations, dry clumps on exposed banks and
			// cooler grass in tree shade. Respect mapped sand and hard surfaces.
			float clump = lut_noise(ground_metres*0.83);
			float wear = smoothstep(0.53,0.94,0.37*clump+0.36*cover+0.22*slope+0.57*shade_sample.g);
			tint *= mix(vec3(0.81,0.78,0.88),vec3(1.18,0.75,0.57),wear);
			tint *= 0.94+0.12*clump+0.24*grain;
			if (mown) tint *= 1.0+0.036*sin(UV.x*0.924+0.4*macro);
		}
		if (slope_turf.a > 0.0 && level < 0.998) {
			float grassed = 1.0 - smoothstep(0.955, 0.99, level + 0.022 * (cover - 0.5));
			vec3 turf = slope_turf.rgb * mix(0.86, 1.12, macro) * mix(0.88, 1.10, cover) * mix(1.0, 0.86, slope);
			tint = mix(tint, turf, grassed * slope_turf.a);
		}
		if (cover_bounds.z != 0.0 && !mown && !dune_sand) {
			vec2 at = (ground_metres - cover_bounds.xy) * cover_bounds.zw;
			vec4 laid = texture(cover_map, at);
			float strength = smoothstep(0.3, 0.7, laid.a) * step(abs(at.x - 0.5), 0.5) * step(abs(at.y - 0.5), 0.5);
			tint = mix(tint, laid.rgb * mix(0.92, 1.06, macro) * mix(0.96, 1.03, cover), strength);
			grain *= 1.0 - 0.6 * strength;
		}
	}
	float shade = v_cloud_shade;
	float bounce;
	ALBEDO = local_light_mask(ground_metres, shade_sample.rgb, bounce) * paint * tint * (1.0 + grain * 0.23) * shade * (wet ? 0.78 : 1.0);
	EMISSION = ALBEDO * (vec3(0.16,0.15,0.13) * bounce + shade_fill(shade_sample.rgb));
	ROUGHNESS = wet ? 0.79 : 0.96;
	SPECULAR = 0.17;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
