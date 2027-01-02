uniform sampler2D shade_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D lamp_field : filter_linear, repeat_disable;
uniform vec4 shade_bounds = vec4(0.0);
uniform vec4 lamp_tint : source_color = vec4(1.0);
uniform bool night = false;
uniform bool ultra_detail = false;
uniform float sun_fraction = 1.0;
// True while the sun casts real shadows, on top of the shade baked into shade_map.
uniform bool cast_shadows = false;
const float SHADE_FILL = 1.15;

vec3 floodlight(vec2 metres) {
	if (shade_bounds.z == 0.0) return vec3(0.0);
	return lamp_tint.rgb * texture(lamp_field, (metres - shade_bounds.xy) * shade_bounds.zw).r;
}

// Light from the open sky in the shade of buildings and stands, as a share of the surface's own
// colour. Where the sun casts real shadows, they and the baked shade darken the same ground, which
// would otherwise turn black.
float shade_fill(vec3 mask) {
	return night || !cast_shadows || shade_bounds.z == 0.0 ? 0.0 : mask.r * SHADE_FILL * sun_fraction;
}

vec3 local_light_mask(vec2 metres, vec3 mask, out float bounce) {
	bounce = 0.0;
	if (shade_bounds.z == 0.0) return vec3(1.0);
	float contact = 1.0 - mask.g * (0.29 + 0.18 * mask.g);
	// Use the footprint channel, independent of the moving sun shadow.
	if (ultra_detail) contact *= 1.0 - 0.30 * smoothstep(0.04,0.94,mask.g);
	if (night) return contact * (vec3(0.86) + floodlight(metres) * 0.36);
	bounce = mask.b * contact * (0.32 + 0.68 * sun_fraction);
	return vec3(contact * (1.0 - mask.r * (0.10 + 0.32 * sun_fraction)));
}

vec3 local_light_filled(vec2 metres, out float bounce, out float fill) {
	bounce = 0.0;
	fill = 0.0;
	if (shade_bounds.z == 0.0) return vec3(1.0);
	vec2 uv = (metres - shade_bounds.xy) * shade_bounds.zw;
	vec3 mask = texture(shade_map, uv, 0.55).rgb;
	fill = shade_fill(mask);
	return local_light_mask(metres, mask, bounce);
}

vec3 local_light(vec2 metres, out float bounce) {
	float fill;
	return local_light_filled(metres, bounce, fill);
}

uniform float grass_stress = 0.0;
uniform sampler2D soil_noise : repeat_enable, filter_linear_mipmap;
uniform bool arid = false;

// Broad soil patches, finer aggregates and streaks of windblown sand.
// Filtered textures retain the same pattern as the viewing distance changes.
vec3 ground_detail(vec2 metres, vec3 base, float slope, float macro, bool sand) {
	bool sandy = sand || (arid && base.r > base.g);
	if (!sandy && base.g <= base.r && base.b > base.r * 0.83) return vec3(1.0);
	float moisture = texture(soil_noise, metres * 0.034).r;
	float fine = texture(soil_noise, metres * 0.45).r;
	if (sandy) {
		vec2 wind = vec2(metres.x + metres.y * 0.6, metres.y - metres.x * 0.6);
		float drift = texture(soil_noise, wind * vec2(0.019, 0.24)).r;
		float stones = smoothstep(0.60, 0.78, fine) * smoothstep(0.40, 0.68, moisture);
		return vec3(0.86 + drift * 0.29 - stones * 0.29) * mix(vec3(0.93,0.87,0.82),vec3(1.09,1.08,1.02),moisture);
	}
	float rough = smoothstep(0.28, 0.74, fine);
	float bare = smoothstep(0.68, 0.84, moisture * 0.65 + macro * 0.21 + fine * 0.14 + grass_stress * 0.17 + slope * 0.24);
	vec3 turf = mix(vec3(0.69,0.80,0.74),vec3(1.16,1.09,0.98),moisture);
	vec3 earth = mix(vec3(1.05,0.79,0.69),vec3(0.68,0.65,0.66),slope);
	return mix(turf,earth,bare) * (0.88 + 0.22 * rough);
}

vec3 turf_color_alpha(vec3 base, float turf, float patchiness, float grain) {
	if (shade_bounds.z == 0.0 || base.g < base.r * 1.015) return base;
	float dry = smoothstep(0.52, 1.30, patchiness + grass_stress * 0.72 + grain * 0.12);
	vec3 grass = mix(base, base * vec3(1.31, 1.00, 0.72), dry);
	// Restore the green in healthy turf. Leave worn soil and arid patches alone.
	if (!night) grass *= mix(vec3(1.0), vec3(0.90, 1.10, 1.01), sun_fraction * (1.0 - dry));
	return mix(vec3(0.43, 0.36, 0.26) * (1.0 + grain * 0.24), grass, turf);
}

vec3 turf_color(vec2 metres, vec3 base, float patchiness, float grain) {
	if (shade_bounds.z == 0.0 || base.g < base.r * 1.015) return base;
	float turf = texture(shade_map, (metres - shade_bounds.xy) * shade_bounds.zw).a;
	return turf_color_alpha(base, turf, patchiness, grain);
}
