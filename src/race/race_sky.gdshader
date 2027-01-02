shader_type sky;
uniform bool ultra_detail = false;

uniform vec4 zenith : source_color;
uniform vec4 horizon : source_color;
uniform vec4 cloud_tint : source_color;
uniform float cover;
uniform bool daylight;
uniform float clear_day = 0.0;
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
	vec3 light = mix(horizon.rgb, zenith.rgb, pow(altitude, 0.53 - 0.19 * clear_day));
	float sun_facing = 0.0;
	if (daylight && LIGHT0_ENABLED) {
		sun_facing = max(dot(EYEDIR,LIGHT0_DIRECTION),0.0);
		float horizon_band = 1.0 - smoothstep(0.0, 0.42, altitude);
		float mie = pow(sun_facing, 5.0) * (0.14 + 0.22 * horizon_band) + 0.16 * pow(sun_facing, 28.0);
		light += LIGHT0_COLOR * (mie + smoothstep(0.99988, 0.99997, sun_facing)) * (1.0 - cover * 0.85);
	}
	vec3 color = light;
	if (EYEDIR.y > 0.0) {
		vec2 p = EYEDIR.xz / (0.12 + altitude) * vec2(1.8, 2.8) + vec2(0.010, 0.004) * TIME;
		// Broad banks, broken edges and a thinner, faster layer of high cloud.
		float bank = cloud_noise(p);
		if (AT_CUBEMAP_PASS) {
			float clouds = smoothstep(0.69-cover, 0.90-cover, bank)*smoothstep(0.0,0.14,altitude);
			color = mix(light, cloud_tint.rgb, clouds);
		} else {
			vec2 curl = p + vec2(bank,cloud_noise(p*1.3+7.0))*0.42;
			float shape = 0.54*bank+0.26*cloud_noise(curl*2.1)+0.14*cloud_noise(curl*4.3)+0.06*cloud_noise(curl*9.1);
			if (ultra_detail && daylight) {
				// Rotate the fine layer away from the grid of the broad banks.
				vec2 eddy = mat2(vec2(0.8,0.6),vec2(-0.6,0.8))*curl;
				float wisps = cloud_noise(eddy*16.0 + vec2(0.0,bank*2.0))*0.68 + cloud_noise(eddy*34.0)*0.32;
				shape += (wisps-0.54)*0.125*clear_day*smoothstep(0.045,0.24,altitude);
			}
			float clouds = smoothstep(0.69-cover, 0.90-cover, shape)*smoothstep(0.0,0.14,altitude);
			float veil = smoothstep(0.53,0.84,cloud_noise(p*vec2(0.75,3.4)+TIME*0.009));
			light = mix(light,cloud_tint.rgb,veil*0.16*smoothstep(0.02,0.28,altitude));
			color = light;
			if (clouds > 0.001) {
				// Cloud volume: darker undersides near the base, warm silver-lining toward the sun.
				float depth = smoothstep(0.71-cover,0.98-cover,shape);
				vec3 cloud_col = cloud_tint.rgb * mix(vec3(1.05),vec3(0.70,0.76,0.86),depth);
				if (ultra_detail) cloud_col *= mix(vec3(1.0),vec3(0.85,0.90,0.97),depth*clear_day);
				if (daylight && LIGHT0_ENABLED) {
					float rim = pow(sun_facing, 6.0) * (1.0 - 0.55 * cover);
					float facing = cloud_noise(p+LIGHT0_DIRECTION.xz*0.17);
					cloud_col += LIGHT0_COLOR * (rim * (0.39-0.29*depth) + (bank-facing)*0.34*clear_day);
				}
				color = mix(light, cloud_col, clouds);
			}
		}
	}
	// Above the highest silhouette the backdrop has zero opacity.
	if (has_backdrop && EYEDIR.y < sin(BACKDROP_PEAK + 0.0016)) {
		vec4 scene = texture(backdrop, vec2(atan(EYEDIR.x, -EYEDIR.z) / 6.2831853 + 0.5, 0.5));
		float elevation = asin(clamp(EYEDIR.y, -1.0, 1.0));
		float top = scene.r * BACKDROP_PEAK;
		float shade = daylight ? 1.0 : 0.08;
		// Distance fades the scenery toward the horizon's own colour, with denser mist near the base.
		float rel_h = clamp(elevation / max(top, 0.001), 0.0, 1.0);
		float base_mist = (1.0 - smoothstep(0.0, 0.45, rel_h)) * 0.28;
		float air = (1.0-scene.a)*(0.13*cover+0.09*sun_facing*sun_facing);
		float haze = clamp(mix(0.82, 0.17, scene.a) + base_mist + air, 0.0, 0.94);
		if (ultra_detail) haze += (1.0-haze)*0.19*clear_day;
		vec3 tint = scene.g > 0.8 ? city_tint.rgb : land_tint.rgb;
		if (scene.g > 0.5 && scene.g < 0.8 && elevation > top - 0.011 - 0.04 * top) {
			tint = vec3(0.90, 0.92, 0.95);
		}
		vec3 body = mix(tint * shade * (0.80 + 0.20 * rel_h), light, haze);
		float inside = 1.0 - smoothstep(top - 0.0016, top + 0.0016, elevation);
		color = mix(color, body, inside * step(0.0005, top));
		if (elevation < 0.0) {
			vec3 below = scene.b > 0.5 ? sea_tint.rgb : land_tint.rgb;
			color = mix(below * shade, horizon.rgb, mix(0.62, 0.28, smoothstep(0.0, 0.05, -elevation)));
		}
	}
	// Keep the sky blue in view without tinting the entire road blue
	// through the environment map used for diffuse light and reflections.
	if (AT_CUBEMAP_PASS) {
		float value = dot(color, vec3(0.2126, 0.7152, 0.0722));
		color = mix(color, vec3(value), 0.40 * clear_day);
	}
	COLOR = color;
}
