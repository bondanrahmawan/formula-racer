uniform sampler2D shade_map : filter_linear_mipmap, repeat_disable;
uniform vec4 shade_bounds = vec4(0.0);
uniform vec4 lamp_tint : source_color = vec4(1.0);
uniform bool night = false;
uniform float sun_fraction = 1.0;

vec3 local_light(vec2 metres) {
	if (shade_bounds.z == 0.0) return vec3(1.0);
	vec2 uv = (metres - shade_bounds.xy) * shade_bounds.zw;
	vec3 mask = texture(shade_map, uv, 0.45).rgb;
	float contact = 1.0 - mask.g * 0.31;
	if (night) return contact * (vec3(0.82) + lamp_tint.rgb * mask.b * 0.62);
	return vec3(contact * (1.0 - mask.r * (0.08 + 0.24 * sun_fraction)));
}
