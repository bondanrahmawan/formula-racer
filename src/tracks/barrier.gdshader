shader_type spatial;
render_mode cull_disabled;
#include "res://src/tracks/circuit_light.gdshaderinc"
varying vec2 wall_position;

void vertex() {
	wall_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

// Each four-metre panel has its own end plates. UV.y spans one whole
// folded rail, concrete wall or impact module. UV2 fixes scratches to it.
uniform vec3 paint : source_color;
uniform bool steel = false;
uniform bool wet = false;

void fragment() {
	vec3 colour = paint * (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2)));
	vec3 base = colour;
	vec2 metres = UV * vec2(4.0,steel ? 0.29 : 1.1);
	vec2 pixel = max(fwidth(metres),vec2(0.001));
	float fade = 1.0-smoothstep(0.025,0.13,max(pixel.x,pixel.y));
	float hardware = 0.0;
	if (fade>0.001) {
		float end = min(UV.x,1.0-UV.x)*4.0;
		float joint = 1.0-smoothstep(0.006,0.018+pixel.x,end);
		float rim = 1.0-smoothstep(0.019,0.04+pixel.x,end);
		colour *= 1.0+0.16*rim-0.68*joint;
		float bolt_y = abs(UV.y-0.5) - (steel ? 0.24 : 0.31);
		vec2 offset = vec2(end-0.10,bolt_y*(steel ? 0.29 : 1.1));
		float radius = length(offset);
		float washer = 1.0-smoothstep(0.025,0.032+pixel.x,radius);
		float head = 1.0-smoothstep(0.012,0.018+pixel.x,radius);
		hardware = washer*fade;
		float highlight = 0.53+0.19*clamp(offset.y*70.0,-1.0,1.0);
		colour = mix(colour,vec3(0.14)+head*highlight,washer);
		// Short transfers of tyre rubber and parallel paint scratches.
		float seed = fract(dot(UV2,vec2(0.193,0.731)));
		float band = UV.y - 0.28 - 0.39*seed + (UV.x-0.5)*(seed-0.45)*0.36;
		float angle = band*(steel ? 31.0 : 92.0);
		float drag = smoothstep(0.03,0.16,UV.x)*(1.0-smoothstep(0.47,0.96,UV.x));
		float smear = (1.0-smoothstep(0.02,0.17,abs(band)))*drag*smoothstep(0.44,0.9,seed);
		float streak = 0.34+0.13*sin(angle)+0.08*sin(angle*2.8);
		colour *= 1.0-smear*streak;
		colour = mix(base,colour,fade);
	}
	float bounce;
	vec3 light = local_light(wall_position,bounce);
	ALBEDO = colour*(wet ? 0.78 : 1.0)*mix(light,vec3(1.0),0.65);
	EMISSION = ALBEDO * (night ? floodlight(wall_position)*0.28 : vec3(0.13,0.12,0.10)*bounce);
	METALLIC = steel ? 0.56 : hardware*0.65;
	ROUGHNESS = wet ? 0.31 : mix(steel ? 0.44 : 0.87,0.36,hardware);
}
