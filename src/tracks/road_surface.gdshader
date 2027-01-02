shader_type spatial;
render_mode cull_disabled;
#include "res://src/tracks/circuit_light.gdshaderinc"

// Water on the road, 0 dry to 1 standing water, away from the rubbered line and on it.
uniform float wetness = 0.0;
uniform float line_wetness = 0.0;
// Linear data, one texel per lane metre. Only the longitudinal axis wraps.
uniform sampler2D evolution : filter_linear, repeat_enable;
uniform float lap_metres = 0.0;
uniform sampler2D residue : filter_linear, repeat_enable;
uniform bool has_soil = false;
uniform sampler2D paving : filter_nearest, repeat_enable;
uniform float road_length = 0.0;
uniform vec2 tunnel = vec2(0.0);
uniform float venue_seed = 0.0;
uniform bool kerb;
uniform bool apron = false;
uniform bool marking = false;
// Optional alternate pigments. The opaque road mesh stores a palette slot in
// vertex alpha, leaving its original RGB intact for the other detail levels.
uniform bool use_ultra_paint = false;
uniform vec3 ultra_paint[4];
uniform vec3 nearby_heads[4];
uniform int lit_heads = 0;
uniform sampler2D fixture_map : filter_linear, repeat_enable;
uniform sampler2D noise_lut : repeat_enable, filter_linear_mipmap, hint_default_white;
// Cloud shadows drifting over the road, matching the ground's (trackside_ground.gdshader).
uniform float cloud_shadow = 0.0;
uniform vec2 cloud_drift = vec2(3.0, 1.0);
varying vec2 road_metres;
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

float cloud_cover_at(vec2 metres) {
	vec2 p = (metres - cloud_drift * TIME) * 0.0045;
	float n = 0.65 * mottling(p) + 0.35 * mottling(p * 2.3 + 7.1);
	return smoothstep(0.56, 0.68, n);
}

// More of the sky's light on a road that runs between tall buildings. By day the paint is darkened
// to match, so sunlit road stays as it was.
uniform float shade_lift = 1.0;

void vertex() {
	if (ultra_detail && use_ultra_paint && COLOR.a < 0.9) {
		COLOR.rgb = ultra_paint[clamp(int(round(COLOR.a * 5.0)) - 1, 0, 3)];
	}
	road_metres = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	v_cloud_shade = cloud_shadow > 0.001 ? (1.0 - cloud_shadow * cloud_cover_at(road_metres)) : 1.0;
}

float lut_noise(vec2 p) {
	return texture(noise_lut, p * (1.0 / 32.0)).r;
}

float lut_noise_g(vec2 p) {
	return texture(noise_lut, p * (1.0 / 32.0)).g;
}

// Smooth metre-scale variation stays legible at speed without a large road texture.
float noise2(vec2 p) {
	return lut_noise(p);
}

// Same order as the mixes in pavement_profile.gd.
const float GRAIN[7] = float[7](0.76,1.15,1.02,1.42,0.73,0.62,1.14);
const float WEAR[7] = float[7](0.12,0.85,0.73,0.46,0.32,0.54,0.96);

float box_mask(vec2 p, vec2 half_size, float noise) {
	vec2 d = abs(p) - half_size;
	return 1.0 - smoothstep(-0.015, 0.022, max(d.x, d.y) + (noise - 0.5) * 0.055);
}

void fragment() {
	float variation = noise2(UV * vec2(0.8, 0.16));
	vec2 detail_uv = UV * vec2(5.0, 1.6);
	float detail_fw = max(fwidth(detail_uv.x), fwidth(detail_uv.y));
	float detail = detail_fw < 1.0 ? mix(noise2(detail_uv), 0.5, smoothstep(0.3, 1.0, detail_fw)) : 0.5;
	float distance_to_line = abs(UV.x - UV2.x);
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		paint = paint * (paint * (paint * 0.305306011 + 0.682171111) + 0.012522878);
	}
	// Lift painted edges before applying rubber, dust and wear.
	if (!night && (kerb || apron || marking)) {
		float pigment = max(paint.r, max(paint.g, paint.b)) - min(paint.r, min(paint.g, paint.b));
		paint *= 1.0 + sun_fraction * (0.05 + 0.10 * pigment);
	}
	float pixel = max(fwidth(UV.x),fwidth(UV.y));
	float close_detail = 1.0 - smoothstep(0.035,0.20,pixel);
	float grain = 1.0;
	float polish = 0.0;
	float steel = 0.0;
	float soil = 0.0;
	float rubber = 0.0;
	if (kerb) {
		// Tyre rubber builds up only where the line runs over the kerb, mostly at the apex and
		// exit, as streaks drawn out along the track. The paint elsewhere stays clean.
		float contact = 1.0 - smoothstep(0.7, 3.0, distance_to_line);
		vec2 streak_uv = UV * vec2(6.0, 0.35);
		float streak_fw = max(fwidth(streak_uv.x), fwidth(streak_uv.y));
		float streak = mix(noise2(streak_uv), 0.5, smoothstep(0.3, 1.0, streak_fw));
		float scuff = smoothstep(0.32, 0.75, streak * 0.8 + variation * 0.2);
		rubber = contact * (0.06 + 0.39 * scuff);
		// UV2.y spans the full kerb even when the kerb flares or tapers.
		float rim = 1.0-smoothstep(0.0,0.17,min(UV2.y,1.0-UV2.y));
		float pits = hash_cell(floor(road_metres*26.0));
		float chips = smoothstep(0.69,0.84,0.52*detail+0.28*variation+0.20*pits+0.14*rim);
		float exposed = close_detail * chips * (0.30+0.43*contact+0.23*rim);
		paint = mix(paint,vec3(0.52,0.51,0.47)*(0.72+0.39*pits),exposed);
		float dirt = smoothstep(0.63,1.0,UV2.y)*(0.10+0.36*variation);
		paint = mix(paint,vec3(0.31,0.25,0.18),dirt);
		polish = 0.12*contact*streak;
	} else if (apron) {
		grain = 0.72;
		if (UV2.y > 1.5) {
			float turf = smoothstep(2.08,3.0,UV2.y+(detail-0.5)*0.63);
			paint = mix(paint,vec3(0.35,0.42,0.19),turf)*(0.65+0.62*detail);
			grain = 1.4;
		} else if (UV2.y < -0.5) {
			float rim = smoothstep(0.30,0.42,abs(UV2.y+1.5));
			float slot = smoothstep(0.20,0.33,abs(fract(UV.y*12.5)-0.5));
			float frame = smoothstep(0.45,0.49,abs(fract(UV.y)-0.5));
			float bars = mix(0.42,max(frame,slot),close_detail);
			steel = max(rim,bars);
			paint = mix(vec3(0.105,0.11,0.105),vec3(0.45,0.46,0.44),steel)*(0.81+0.27*variation);
		} else {
			float edge = smoothstep(0.86,1.0,UV2.y);
			float dust = edge*(0.08+0.23*detail)*variation;
			paint = mix(paint,vec3(0.52,0.43,0.28),dust);
		}
	} else if (marking) {
		grain = 0.45;
		float band = 1.0 - smoothstep(0.55, 1.55, distance_to_line);
		rubber = (0.02 + 0.12 * UV2.y) * band * (0.7 + 0.4 * detail);
	} else {
		// A faint rubbered line all round the lap, darker with wheel paths where cars brake.
		if (road_length > 0.0) {
			vec4 spec = texture(paving, vec2(0.25, UV.y / road_length));
			int kind = int(round(spec.b * 6.0));
			float wear = WEAR[kind];
			grain = GRAIN[kind];
			float edge = (UV.x < 0.0 ? spec.r : spec.g) * 16.0 - abs(UV.x);
			float near = 1.0 - smoothstep(38.0, 115.0, length(VERTEX));
			float stain = (1.0 - smoothstep(0.15, 1.6, edge)) * (0.06 + 0.19 * variation);
			paint *= mix(vec3(1.0), vec3(0.86, 0.69, 0.51), stain);
			paint *= 1.0 - spec.a * 0.08;
			if (near > 0.001) {
				// Fixed in road coordinates, independent of the weather and session clock.
				vec2 p = UV + vec2(0.0, venue_seed);
				float cell = floor(p.y / 23.0);
				float pick = hash_cell(vec2(cell, venue_seed));
				float along = mod(p.y, 23.0) - 11.5;
				float across = p.x - (pick - 0.5) * 10.0;
				vec2 cut = abs(vec2(across+0.04*along,along)) - vec2(0.52+1.4*fract(pick*17.0),1.5+5.0*fract(pick*31.0));
				float border = max(cut.x,cut.y)+(detail-0.5)*0.095;
				float tar = 0.0;
				if (pick < wear*0.68) {
					float fill = near*(1.0-smoothstep(-0.04,0.04,border));
					paint *= 1.0-fill*(0.083+0.14*fract(pick*53.0));
					grain *= 1.0-0.30*fill;
					if (close_detail > 0.001) tar += close_detail*0.33*(1.0-smoothstep(0.014,0.055,abs(border)));
				}
				if (close_detail > 0.001) {
					vec2 cuts = texture(paving,vec2(0.75,UV.y/road_length)).rg;
					float phase = fract(UV.y*float(textureSize(paving,0).y)/road_length);
					float gap = 2.0*min(phase,1.0-phase)+(detail-0.5)*0.04;
					float seam = phase<0.5 ? cuts.x : cuts.y;
					tar += 0.38*seam*close_detail*(1.0-smoothstep(0.015,0.067,abs(gap)));
					float pass = 3.3 + 0.95 * fract(venue_seed * 0.073);
					float joint = abs(mod(p.x + venue_seed * 0.13 + (variation - 0.5) * 0.06, pass) - 0.5 * pass);
					float seal = ultra_detail ? 0.11 + 0.22 * wear : 0.045 + 0.18 * wear;
					tar += close_detail * seal * (0.52 + variation) * (1.0 - smoothstep(0.01, 0.045, joint));
				}
				if (kind == 5) tar += 0.32 * (1.0 - smoothstep(0.01, 0.05, abs(mod(p.y, 5.0) - 2.5)));
				float crack = abs(across - 1.4 - 0.5 * (variation - 0.5) - 0.09 * (detail - 0.5));
				tar += wear * 0.48 * (1.0 - smoothstep(0.012, 0.045, crack)) * (1.0 - smoothstep(2.0, 5.0, abs(along)));
				// Recessed metal grates and remnants of public-road centre markings.
				if (kind == 2 || kind == 6 || pick < 0.16) {
					float cover = box_mask(vec2(edge - 0.49, along + 6.0), vec2(0.23, 0.34), 0.5);
					tar += cover * (0.42 + 0.23 * close_detail * cos(p.y * 68.0));
				}
				if (kind == 2) {
					float old = box_mask(vec2(p.x - 0.35, mod(p.y, 9.0) - 4.5), vec2(0.06, 1.6), detail);
					paint += vec3(0.085 * old * variation * near);
				}
				float oil = step(0.72, pick) * (1.0 - smoothstep(0.05, 0.72, length(vec2(across, (along - 5.0) * 0.46)) + 0.34 * variation));
				paint *= 1.0 - near * min(0.76,tar + oil * 0.27 * wear);
				float shoulder = 1.0-smoothstep(0.01,0.24,edge+0.18*(detail-0.5));
				paint = mix(paint,vec3(0.39,0.33,0.22),shoulder*near*(0.14+0.29*variation));
			}
		}
		float width = 1.35 + variation * 0.75;
		float band = 1.0 - smoothstep(0.55, width, distance_to_line);
		float wander = (variation-0.5)*0.24;
		float wheel_paths = 1.0 - smoothstep(0.10, 0.48, abs(abs(UV.x-UV2.x+wander) - 0.78));
		if (UV2.y>0.01 && distance_to_line<2.0) {
			float scrub = noise2(UV*vec2(14.0,0.32)+venue_seed);
			float trail = smoothstep(0.32,0.87,scrub)*close_detail;
			polish = UV2.y*wheel_paths*(0.045+0.14*trail);
			wheel_paths *= 0.85+0.65*trail;
		}
		rubber = ((0.035 + 0.19 * UV2.y) * band + (0.025 + 0.16 * UV2.y) * wheel_paths) * (0.74 + 0.42 * detail);
	}
	// The line dries first: within about 1.5 m of it the road shows the line's water.
	bool damp = wetness > 0.0 || line_wetness > 0.0;
	float water = damp ? mix(line_wetness, wetness, smoothstep(1.5, 4.0, distance_to_line)) : 0.0;
	float fragments = 0.0;
	if (lap_metres > 0.0 && !kerb && !apron) {
		vec2 grid = vec2(textureSize(evolution, 0));
		vec2 coord = vec2(clamp(0.5 + UV.x / grid.x, 0.5 / grid.x, 1.0 - 0.5 / grid.x), UV.y / lap_metres + 0.5 / grid.y);
		vec4 state = texture(evolution, coord);
		// Dry, clean asphalt needs only the rubber and fragment texture.
		if (damp || has_soil) {
			vec2 film = texture(residue, coord).rg;
			float pool = state.a * 0.36 * smoothstep(0.0, 0.48, wetness);
			float retained = film.g * 0.32 * (1.0 - water) * smoothstep(0.0, 0.35, wetness);
			water = clamp(water + pool + retained - state.b, 0.0, 1.0);
			soil = film.r * (0.42 + 0.58 * detail) * (marking ? 0.55 : 1.0);
			paint = mix(paint, vec3(0.39, 0.28, 0.17), soil);
		}
		rubber = min(0.72, rubber + state.r * (0.19 + 0.12 * detail) * (marking ? 0.65 : 1.0));
		// Break up the edges of loose rubber and fade tiny specks in the distance.
		float chips = smoothstep(0.55, 0.78, detail);
		fragments = state.g * (0.14 + 0.62 * chips) * (marking ? 0.4 : 1.0);
	}
	float sheen = smoothstep(0.04, 1.0, water) * (0.85 + 0.3 * variation);
	sheen = clamp(sheen, 0.0, 1.0);
	// Fine anti-aliased asphalt aggregate grain + subtle normal micro-bump for speed cue and sparkle.
	bool fine_asphalt = ultra_detail && !kerb && !marking && !apron;
	vec2 agg_uv = road_metres * (fine_asphalt ? 22.0 : 14.0);
	float agg_fw = max(fwidth(agg_uv.x), fwidth(agg_uv.y));
	// Fade the grain before it reaches pixel size, where it would crawl at speed.
	float agg_fade = 1.0 - smoothstep(0.15, 0.6, agg_fw);
	float agg = 0.0;
	float h = 0.0;
	if (agg_fade > 0.01 && !kerb) {
		// Rotate the fine fraction so the crushed stone has no square grid.
		vec2 fine = mat2(vec2(0.8,0.6),vec2(-0.6,0.8))*agg_uv*2.3;
		float stone = lut_noise_g(agg_uv);
		float fine_mix = agg_fw < 0.43 ? mix(0.5,lut_noise_g(fine+4.1),1.0-smoothstep(0.12,0.43,agg_fw)) : 0.5;
		float a0 = stone*0.63+fine_mix*0.37-0.5;
		a0 += 0.26*smoothstep(0.69,0.89,fine_mix)-0.14*(1.0-smoothstep(0.10,0.30,stone));
		agg = a0 * agg_fade * grain;
		// Subtle screen-space normal perturbation from smooth metre-scale + aggregate height.
		h = (detail - 0.5) * 0.45 + agg * 0.55;
	}
	if (!kerb && !marking) {
		vec3 dpdx = dFdx(VERTEX);
		vec3 dpdy = dFdy(VERTEX);
		float dhdx = dFdx(h);
		float dhdy = dFdy(h);
		if (agg_fade > 0.01) {
			vec3 bump = normalize(NORMAL - (dpdx * dhdx + dpdy * dhdy) * (0.045 * agg_fade * (1.0 - 0.65 * sheen)));
			if (dot(bump, NORMAL) > 0.5) {
				NORMAL = bump;
			}
		}
	}
	// R is the overlap of actual floodlight cones. G/B are board spill and hue.
	vec4 fixture = vec4(0.0);
	float flood_pool = 0.0;
	vec3 spill = vec3(0.0);
	if (night) {
		if (road_length > 0.0) {
			vec2 lamp_uv = vec2(clamp(0.5 + UV.x / 22.5, 0.056, 0.944), (UV.y + 1.0) / road_length);
			fixture = texture(fixture_map, lamp_uv);
		}
		flood_pool = mix(fixture.r, 0.64, fixture.a);
		vec3 board = 0.5 + 0.5 * cos(6.283185 * (fixture.b + vec3(0.0, 0.667, 0.333)));
		spill = board * fixture.g;
	}
	float shade = v_cloud_shade;
	float night_lift = night ? (0.77 + 0.67 * flood_pool) : 1.0;
	if (ultra_detail) {
		// Long variations in paving density run with the road. Fine stone and
		// paint wear use the existing filtered grain and disappear at speed/distance.
		float streaks = lut_noise_g(UV*vec2(2.7,0.13)) - 0.5;
		if (kerb || marking || apron) {
			float abrasion = smoothstep(0.51,0.80,variation*0.42+detail*0.58+0.19*streaks);
			paint = mix(paint,vec3(0.38,0.36,0.33),0.045+close_detail*abrasion*0.29);
			paint *= 0.91 + 0.11*streaks;
		} else {
			float dry = 1.0-sheen;
			// Road-scale wear remains visible after the fine aggregate has filtered out.
			float pass_wear = lut_noise(UV*vec2(1.12,0.045)+venue_seed)-0.5;
			paint *= 0.905 + 0.038*streaks + 0.061*(variation-0.5) + 0.055*agg + 0.07*pass_wear;
			rubber = min(0.76,rubber*(1.04+streaks*0.18+pass_wear*0.26));
			float grazing = 1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
			polish += dry*grazing*grazing*(0.073+0.039*pass_wear);
		}
	}
	// Water darkens the asphalt; painted kerbs and lines darken less so they stay readable in the rain.
	float soak = mix(1.0, (kerb || marking) ? 0.90 : 0.76, sheen);
	float bounce;
	vec3 diffuse = paint * (0.96 + 0.08 * variation + agg * 0.15) * (1.0 - rubber) * (1.0 - fragments) * soak;
	float fill;
	ALBEDO = local_light_filled(road_metres,bounce,fill) * diffuse * shade * night_lift;
	if (!night) ALBEDO *= 1.0 - 0.27 * (shade_lift - 1.0);
	EMISSION = diffuse * vec3(0.31,0.30,0.28) * bounce + ALBEDO * fill * shade_lift;
	if (tunnel.y > 0.0) {
		// Ten-metre ceiling bays with daylight through the open left side.
		float station = UV.y-tunnel.x;
		float roof = smoothstep(0.0,18.0,min(station,tunnel.y-UV.y));
		float pool = 0.85-0.15*cos(station*0.6283185);
		float side = 1.0-smoothstep(0.0,12.0,abs(UV.x+3.6));
		vec3 reflected = vec3(1.0,0.87,0.69)*pool*(0.43+0.21*side);
		if (!night) reflected = (reflected + vec3(0.16,0.20,0.25)*side) * shade_lift;
		ALBEDO *= 1.0-(night ? 0.08 : 0.27)*roof;
		EMISSION = mix(EMISSION,diffuse*reflected*(night ? 0.73 : 1.0),roof);
	}
	ROUGHNESS = clamp(mix((marking ? 0.70 : 0.86) + (grain - 1.0) * 0.14 - rubber * 0.28 - agg * 0.12 - polish - steel*0.37, mix(0.13, 0.33, variation), sheen) + 0.16 * fragments, 0.08, 0.98);
	METALLIC = steel*0.58;
	SPECULAR = mix(0.33, 0.78, sheen);
	if (night) {
		// Stretch reflected highlights toward the viewer on wet asphalt.
		float grazing = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float gloss = sheen * grazing * grazing * (0.6 + 0.8 * detail);
		vec3 lamps = mix(lamp_tint.rgb, vec3(1.0, 0.77, 0.5), fixture.a);
		// A rough water film blurs the reflected lamp vertically more than laterally.
		float reflection = 0.0;
		if (lit_heads > 0 && sheen > 0.03 && !kerb) {
			vec3 mirror = reflect(-VIEW, NORMAL);
			vec3 across = normalize(cross(NORMAL, VIEW) + vec3(0.00001));
			for (int i = 0; i < 4; i++) {
				if (i >= lit_heads) break;
				vec3 offset = (VIEW_MATRIX * vec4(nearby_heads[i], 1.0)).xyz - VERTEX;
				vec3 ray = normalize(offset);
				float miss = dot(ray, across) + (detail - 0.5) * 0.08;
				float stretch = smoothstep(0.50, 0.99, dot(mirror, ray));
				reflection += stretch * exp(-miss * miss * 280.0) * (1.0 - smoothstep(45.0, 100.0, length(offset)));
			}
		}
		EMISSION += (lamps * (flood_pool * (0.062 + 0.17 * gloss) + reflection * gloss * 0.65)
		          + spill * (0.022 + 0.13 * gloss)) * (1.0 - 0.35 * rubber);
	}
}
