shader_type spatial;
render_mode cull_disabled;
#include "res://src/tracks/circuit_light.gdshaderinc"

// Blades of grass, coloured by their vertex and instance colours and lit like the ground they
// stand on, from both sides. They shrink into it between half of reach and reach metres away.
uniform bool wet;
uniform float reach = 80.0;
varying vec2 metres;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	VERTEX.y *= 1.0 - smoothstep(reach * 0.5, reach, distance(foot, CAMERA_POSITION_WORLD));
	metres = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		paint = pow(paint, vec3(2.2));
	}
	float bounce;
	float fill;
	vec3 light = local_light_filled(metres, bounce, fill);
	ALBEDO = light * paint * (wet ? 0.78 : 1.0);
	EMISSION = ALBEDO * (vec3(0.16, 0.15, 0.13) * bounce + fill);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.96;
	SPECULAR = 0.17;
}
