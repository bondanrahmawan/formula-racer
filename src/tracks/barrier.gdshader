shader_type spatial;
render_mode cull_disabled;
#include "res://src/tracks/circuit_light.gdshaderinc"
varying vec2 wall_position;
// Sponsors' boards painted on lengths of the barrier. CUSTOM0 holds the place on the board, across
// and down from 0 to 1, the board's row in board_art, or -1 for none, and 1 on a flat wall.
uniform bool boards = false;
uniform sampler2D board_art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec4 board;

void vertex() {
	board = boards ? CUSTOM0 : vec4(0.0,0.0,-1.0,0.0);
	wall_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

// Each four-metre panel has its own end plates. UV.y spans one whole
// folded rail, concrete wall or impact module. UV2 fixes scratches to it.
uniform vec3 paint : source_color;
uniform bool steel = false;
uniform bool wet = false;

void fragment() {
	vec3 colour = paint * (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2)));
	vec2 step_x = dFdx(board.xy)*vec2(1.0,0.125);
	vec2 step_y = dFdy(board.xy)*vec2(1.0,0.125);
	bool painted = boards && board.z>-0.5;
	if (painted) {
		vec2 at = vec2(board.x,(floor(board.z+0.5)+clamp(board.y,0.03,0.97))*0.125);
		colour = textureGrad(board_art,at,step_x,step_y).rgb * (0.82+0.18*COLOR.b);
	}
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
	if (ultra_detail) {
		float foot = 1.0-smoothstep(0.0,0.32,UV.y);
		float weather = fract(dot(floor(UV2),vec2(0.317,0.173)));
		if (painted) {
			colour = mix(colour,vec3(0.56,0.54,0.50),0.055+0.04*weather);
		} else if (steel) {
			float flute = cos(UV.y*12.566);
			colour *= vec3(0.87,0.92,0.97)*(0.94+0.14*flute+0.09*weather);
		} else {
			float seam = 1.0-smoothstep(0.015,0.065+pixel.y,abs(fract(UV.y*4.0+0.5)-0.5));
			colour *= (0.87+0.09*weather)*(1.0-0.28*seam*fade);
		}
		colour *= 1.0-0.26*foot;
	}
	ALBEDO = colour*(wet ? 0.78 : 1.0)*mix(light,vec3(1.0),0.65);
	EMISSION = ALBEDO * (night ? floodlight(wall_position)*0.28 : vec3(0.13,0.12,0.10)*bounce);
	METALLIC = steel && !painted ? 0.56 : hardware*0.65;
	ROUGHNESS = wet ? 0.31 : mix(steel ? 0.44 : 0.87,0.36,hardware);
	if (ultra_detail && steel && !painted && !wet) ROUGHNESS = 0.32+0.08*hardware;
}
