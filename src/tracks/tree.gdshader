shader_type spatial;
#include "res://src/tracks/circuit_light.gdshaderinc"
varying vec3 reflected;

// Trees and bushes, coloured by their vertex and instance colours, swaying in the wind: the
// crown moves more than the foot, each tree a little out of step with its neighbours.
uniform bool wet;
uniform float clear_day = 0.0;
// Sway in shares of the tree's width at its top.
uniform float sway = 0.03;
uniform sampler2D leaf_noise : repeat_enable, filter_linear_mipmap;
varying vec2 leaf_uv;
varying float crown_y;
varying float v_far;

vec3 srgb_to_linear_fast(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

void vertex() {
	bool far_crown = UV.x > 0.99;
	v_far = far_crown ? 1.0 : 0.0;
	// Crown proportions vary by planted position, independent of wind.
	if (far_crown) {
		float base = COLOR.a;
		float y = (VERTEX.y - 0.18) / 0.82;
		VERTEX.y = mix(base, 1.0, y);
		if (base < 0.25 && y > 0.5) VERTEX.xz *= 0.60;
		leaf_uv = vec2(0.0);
		crown_y = clamp(VERTEX.y, 0.0, 1.0);
		if (night) {
			vec3 metres = mat3(MODEL_MATRIX) * VERTEX;
			reflected = floodlight(MODEL_MATRIX[3].xz + metres.xz) * 0.37;
		} else {
			reflected = vec3(0.0);
		}
	} else {
		float phase = dot(MODEL_MATRIX[3].xz, vec2(0.11, 0.07));
		float bend = VERTEX.y * VERTEX.y;
		float shape = dot(VERTEX.xz, vec2(3.7, 6.1)) + phase * 7.13;
		// Clipped hedges and flower beds, marked by UV.x = 0.5, keep their trimmed shape.
		float loose = UV.x > 0.45 && UV.x < 0.55 ? 0.0 : 1.0;
		VERTEX.xz *= 1.0 + loose * 0.135 * sin(shape + 8.0 * VERTEX.y);
		VERTEX.y += loose * 0.043 * sin(shape) * VERTEX.y;
		if (ultra_detail && loose>0.0) {
			// Displace shared ring vertices consistently, keeping the trunk fixed.
			float crown = smoothstep(0.075,0.26,length(VERTEX.xz));
			float bough = sin(shape*2.21+VERTEX.y*16.0);
			VERTEX.xz *= 1.0+crown*0.13*bough;
			VERTEX.y += crown*(0.021*bough-0.012);
			VERTEX.x += 0.052*bend*sin(phase*3.0);
		}
		vec3 metres = mat3(MODEL_MATRIX) * VERTEX;
		leaf_uv = (metres.xy + metres.z * vec2(0.67, -0.42)) * 0.17 + phase;
		crown_y = clamp(VERTEX.y, 0.0, 1.0);
		reflected = night ? floodlight(MODEL_MATRIX[3].xz+metres.xz)*0.37 : vec3(0.0);
		vec2 wind = sin(TIME * vec2(1.4, 1.1) + phase * vec2(1.0, 1.3));
		VERTEX.xz += wind * vec2(1.0, 0.7) * (sway * bend * mix(0.15, 1.0, loose));
	}
}

void fragment() {
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		paint = srgb_to_linear_fast(paint);
	}
	// Vertical ambient occlusion: cooler shaded undersides, warmer sunlit crown tips.
	vec3 height_shade = mix(vec3(0.74, 0.79, 0.84), vec3(1.08, 1.06, 0.97), smoothstep(0.15, 0.92, crown_y));
	// Apply only to foliage, leaving bark, dry scrub and pale trunks alone.
	float leaf = smoothstep(0.0, 0.09, paint.g - max(paint.r, paint.b));
	paint *= mix(vec3(1.0), vec3(0.86, 0.98, 0.86), clear_day * leaf);
	if (v_far < 0.5) {
		float clump = texture(leaf_noise, leaf_uv).r;
		float detail = smoothstep(0.22, 0.78, clump);
		paint *= mix(vec3(0.63, 0.70, 0.75), vec3(1.22, 1.16, 1.02), detail);
	} else {
		paint *= vec3(0.925, 0.93, 0.885);
	}
	if (ultra_detail) {
		// Match the dark forest interior across the near and distant meshes.
		float crown = smoothstep(0.18,0.96,crown_y);
		paint *= mix(vec3(0.68,0.74,0.83),vec3(0.99,0.95,0.88),crown);
		if (v_far<0.5) {
			float needles = texture(leaf_noise,leaf_uv*3.7).r;
			paint *= 0.82 + 0.31*smoothstep(0.19,0.78,needles);
		}
	}
	ALBEDO = paint * height_shade * (wet ? 0.78 : 1.0) * mix(0.69,1.0,smoothstep(0.0,0.17,crown_y));
	EMISSION = ALBEDO * reflected;
	SPECULAR = 0.5 - 0.24 * clear_day * leaf;
	ROUGHNESS = wet ? 0.6 : 0.87;
}
