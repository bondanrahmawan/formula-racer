shader_type spatial;
// The lining of Monaco's tunnel, on boxes ten metres apart along the road, each with its lamp at
// its middle: the light the lamps throw on the roof and the hill-side wall, day and night, with
// panel joints and sponsors' boards on the wall. The instance colour is not a tint: green marks a
// roof, red the board's number out of sixteen.
#include "res://src/tracks/circuit_light.gdshaderinc"
uniform bool wet = false;
uniform sampler2D board_art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 place;
varying vec3 facing;
varying flat vec2 kind;
const float LAMP_LANE = -3.6;

void vertex() {
	place = VERTEX * vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	facing = NORMAL;
	kind = COLOR.rg;
}

// A line across a coordinate, width metres wide, that fades instead of shimmering far away.
float line(float at, float width, float pixel) {
	return (1.0-smoothstep(width*0.5,width*0.5+pixel,abs(at))) * clamp(width/max(pixel,0.001),0.0,1.0);
}

void fragment() {
	vec3 pixel = fwidth(place);
	float beat = cos(place.z*0.6283185);
	float along = abs(fract(place.z/2.5)-0.5)*2.5;
	vec3 warm = vec3(1.0,0.84,0.62);
	vec3 base;
	vec3 lit = vec3(0.0);
	if (kind.g > 0.5) {
		base = vec3(0.30,0.285,0.26);
		if (facing.y < -0.5) {
			float away = place.x-LAMP_LANE;
			base *= 1.0-0.45*line(along,0.05,pixel.z);
			base *= 1.0-0.35*line(abs(place.x-1.2)-0.9,0.07,pixel.x);
			// A cable tray along the roof.
			base = mix(base,vec3(0.13,0.13,0.135),line(place.x-3.3,0.45,pixel.x));
			lit = warm*(0.34+(0.95+0.35*beat)*exp(-away*away/5.5)+0.34*exp(-away*away/42.0));
		}
	} else {
		float up = place.y+3.35;
		base = mix(vec3(0.55,0.53,0.47),vec3(0.40,0.385,0.35),smoothstep(3.2-pixel.y,3.2+pixel.y,up));
		if (facing.x < -0.5) {
			base *= 1.0-0.42*line(along,0.045,pixel.z);
			base *= 1.0-0.30*line(up-3.2,0.05,pixel.y);
			base = mix(base,vec3(0.62,0.40,0.10),line(up-2.72,0.18,pixel.y));
			base *= 1.0-0.35*(1.0-smoothstep(0.0,1.1,up));
			vec2 at = vec2((place.z+4.0)/8.0,(2.4-up)/1.0);
			vec2 across = dFdx(at)*vec2(1.0,0.125);
			vec2 down = dFdy(at)*vec2(1.0,0.125);
			if (at.x>0.0 && at.x<1.0 && at.y>0.0 && at.y<1.0) {
				float row = floor(kind.r*16.0+0.5);
				base = textureGrad(board_art,vec2(at.x,(row+clamp(at.y,0.03,0.97))*0.125),across,down).rgb*0.8;
			}
			lit = warm*(0.52+0.10*beat)*mix(1.0,0.62,smoothstep(2.0,6.5,up));
			// By day the open side lets the sky in off the sea.
			if (!night) lit += vec3(0.16,0.20,0.25)*0.7;
		}
	}
	ALBEDO = base*0.6;
	EMISSION = base*lit;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
}
