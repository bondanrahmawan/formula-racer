shader_type sky;

uniform vec4 zenith : source_color;
uniform vec4 horizon : source_color;
uniform vec4 cloud_tint : source_color;
uniform float cover;
uniform bool daylight;
// The circuit's distant scenery, one texel per direction around the horizon (u = 0 behind -Z,
// turning toward +X): r is the silhouette's top as a share of BACKDROP_PEAK radians above the
// horizon, g its kind (0 hills, 0.4 mountains, 0.6 snow-capped mountains, 1 city), b 1 where the sea
// lies below the horizon, a its nearness (0 lost in the haze, 1 close).
uniform sampler2D backdrop : filter_linear, repeat_enable;
uniform bool has_backdrop = false;
uniform vec4 land_tint : source_color = vec4(0.36, 0.42, 0.31, 1.0);
uniform vec4 city_tint : source_color = vec4(0.50, 0.53, 0.58, 1.0);
uniform vec4 sea_tint : source_color = vec4(0.25, 0.43, 0.52, 1.0);
const float BACKDROP_PEAK = 0.25;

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
	vec2 p = EYEDIR.xz / (0.12 + altitude) * vec2(1.8, 2.8) + vec2(0.010, 0.004) * TIME;
	float shape = 0.60*cloud_noise(p)+0.28*cloud_noise(p*2.1)+0.12*cloud_noise(p*4.3);
	float clouds = smoothstep(0.73-cover, 0.96-cover, shape)*smoothstep(0.0,0.11,altitude);
	float sun_facing = 0.0;
	if (daylight && LIGHT0_ENABLED) {
		sun_facing = max(dot(EYEDIR,LIGHT0_DIRECTION),0.0);
		light += LIGHT0_COLOR*(0.15*pow(sun_facing,28.0)+smoothstep(0.99990,0.99998,sun_facing))*(1.0-cover);
	}
	// Cloud volume: darker undersides near the base, warm silver-lining toward the sun.
	vec3 cloud_col = cloud_tint.rgb * (0.76 + 0.30 * shape);
	if (daylight && LIGHT0_ENABLED) {
		float rim = pow(sun_facing, 6.0) * (1.0 - 0.55 * cover);
		cloud_col += LIGHT0_COLOR * rim * (0.28 * (1.0 - shape * 0.4));
	}
	vec3 color = mix(light, cloud_col, clouds);
	if (has_backdrop) {
		vec4 scene = texture(backdrop, vec2(atan(EYEDIR.x, -EYEDIR.z) / 6.2831853 + 0.5, 0.5));
		float elevation = asin(clamp(EYEDIR.y, -1.0, 1.0));
		float top = scene.r * BACKDROP_PEAK;
		float shade = daylight ? 1.0 : 0.08;
		// Distance fades the scenery toward the horizon's own colour.
		float haze = mix(0.82, 0.28, scene.a);
		vec3 tint = scene.g > 0.8 ? city_tint.rgb : land_tint.rgb;
		if (scene.g > 0.5 && scene.g < 0.8 && elevation > top - 0.011 - 0.04 * top) {
			tint = vec3(0.90, 0.92, 0.95);
		}
		vec3 body = mix(tint * shade * (0.82 + 0.18 * clamp(elevation / max(top, 0.001), 0.0, 1.0)), light, haze);
		float inside = 1.0 - smoothstep(top - 0.0012, top + 0.0012, elevation);
		color = mix(color, body, inside * step(0.0005, top));
		if (elevation < 0.0) {
			vec3 below = scene.b > 0.5 ? sea_tint.rgb : land_tint.rgb;
			color = mix(below * shade, horizon.rgb, mix(0.55, 0.30, smoothstep(0.0, 0.05, -elevation)));
		}
	}
	COLOR = color;
}
