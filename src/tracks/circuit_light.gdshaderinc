uniform sampler2D shade_map : filter_linear_mipmap, repeat_disable;
uniform vec4 shade_bounds = vec4(0.0);
uniform vec4 lamp_tint : source_color = vec4(1.0);
uniform bool night = false;
uniform float sun_fraction = 1.0;

vec3 local_light(vec2 metres) {
	if (shade_bounds.z == 0.0) return vec3(1.0);
	vec2 uv = (metres - shade_bounds.xy) * shade_bounds.zw;
	vec3 mask = texture(shade_map, uv, 0.55).rgb;
	float contact = 1.0 - mask.g * 0.34;
	if (night) return contact * (vec3(0.82) + lamp_tint.rgb * mask.b * 0.62);
	return vec3(contact * (1.0 - mask.r * (0.10 + 0.32 * sun_fraction)));
}

uniform float grass_stress = 0.0;

vec3 turf_color(vec2 metres, vec3 base, float patchiness, float grain) {
	if (shade_bounds.z == 0.0 || base.g < base.r * 1.015) return base;
	float turf = texture(shade_map, (metres - shade_bounds.xy) * shade_bounds.zw).a;
	float dry = smoothstep(0.52, 1.30, patchiness + grass_stress * 0.72 + grain * 0.12);
	vec3 grass = mix(base, base * vec3(1.31, 1.00, 0.72), dry);
	// Restore the green in healthy turf. Leave worn soil and arid patches alone.
	if (!night) grass *= mix(vec3(1.0), vec3(0.90, 1.10, 1.01), sun_fraction * (1.0 - dry));
	return mix(vec3(0.43, 0.36, 0.26) * (1.0 + grain * 0.24), grass, turf);
}
