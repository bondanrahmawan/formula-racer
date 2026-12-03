shader_type sky;

uniform vec4 zenith : source_color;
uniform vec4 horizon : source_color;
uniform vec4 cloud_tint : source_color;
uniform float cover;
uniform bool daylight;

float hash_cell(vec2 p) {
	vec3 h = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float cloud_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash_cell(i), hash_cell(i+vec2(1,0)), f.x),
	           mix(hash_cell(i+vec2(0,1)), hash_cell(i+1.0), f.x), f.y);
}

void sky() {
	float altitude = max(EYEDIR.y, 0.0);
	vec3 light = mix(horizon.rgb, zenith.rgb, pow(altitude, 0.53));
	vec2 p = EYEDIR.xz / (0.12 + altitude) * vec2(1.8, 2.8);
	float shape = 0.60*cloud_noise(p)+0.28*cloud_noise(p*2.1)+0.12*cloud_noise(p*4.3);
	float clouds = smoothstep(0.73-cover, 0.96-cover, shape)*smoothstep(0.0,0.11,altitude);
	if (daylight && LIGHT0_ENABLED) {
		float facing = max(dot(EYEDIR,LIGHT0_DIRECTION),0.0);
		light += LIGHT0_COLOR*(0.15*pow(facing,28.0)+smoothstep(0.99990,0.99998,facing))*(1.0-cover);
	}
	COLOR = mix(light, cloud_tint.rgb*(0.82+0.24*shape), clouds);
}
