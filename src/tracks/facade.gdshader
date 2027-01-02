shader_type spatial;
// Tall building faces: the wall in its vertex colour, crossed by rows of windows a storey apart.
// UV runs in metres, x along the walls and y up from the ground; a roof has y below zero and no
// windows. UV2.x is a number of the building's own, so each lights its own windows. At night some
// windows glow; in the distance the rows blend into an even shade so they do not shimmer.
uniform bool night = false;
uniform bool ultra_detail = false;
uniform bool wet = false;
uniform vec3 glow : source_color = vec3(1.0, 0.8, 0.52);
// Monaco's painted fronts: shops and doors at street level, shutters, cornices and roof tiles.
// UV2.y is then the wall's height.
uniform bool old_town = false;
const float STOREY = 3.6;
const float BAY = 3.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

varying vec3 spot;
varying float level_up;
// The building's own picks: shuttered or not, its roof's number, which way its tiles run and
// their shade; and its shutters' colour.
varying flat vec4 picks;
varying flat vec3 shutters;

// Colours picked by a number from 0 to 1.
vec3 shutter_colour(float pick) {
	if (pick<0.30) return vec3(0.055,0.155,0.115);
	if (pick<0.52) return vec3(0.13,0.21,0.27);
	if (pick<0.72) return vec3(0.17,0.095,0.055);
	return vec3(0.50,0.49,0.43);
}

vec3 awning_colour(float pick) {
	if (pick<0.25) return vec3(0.42,0.035,0.04);
	if (pick<0.45) return vec3(0.03,0.13,0.085);
	if (pick<0.65) return vec3(0.035,0.07,0.20);
	if (pick<0.85) return vec3(0.62,0.52,0.36);
	return vec3(0.52,0.22,0.03);
}

void vertex() {
	if (old_town) {
		spot = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
		level_up = NORMAL.y;
		float number = floor(UV2.x*1000.0+0.5)/1000.0;
		picks = vec4(step(hash(vec2(number,37.0)),0.64)*step(UV2.y,48.0),hash(vec2(number,91.0)),
			hash(vec2(number,5.0)),hash(vec2(number,17.0)));
		shutters = shutter_colour(hash(vec2(number,53.0)));
	}
}

void fragment() {
	// The number comes back from interpolation a hair off, which the hashes would turn into a
	// different window at every pixel, so it is rounded.
	float seed_id = floor(UV2.x * 1000.0 + 0.5) / 1000.0;
	vec3 wall = COLOR.rgb;
	float above = UV.y;
	float storey = floor(above / STOREY);
	float style = hash(vec2(seed_id, 13.0));
	float spacing = BAY * mix(0.78,1.22,style);
	float bay = floor(UV.x / spacing);
	vec2 cell = fract(vec2(UV.x / spacing,above / STOREY));
	float fw_x = fwidth(UV.x) / spacing;
	float fw_y = fwidth(above) / STOREY;
	float aa_x = clamp(fw_x * 0.75, 0.005, 0.14);
	float aa_y = clamp(fw_y * 0.75, 0.005, 0.14);
	// A shuttered front has narrower windows, and the last part storey under the cornice none.
	float shuttered = old_town ? picks.x : 0.0;
	float edge = mix(0.14,0.30,shuttered);
	float whole = old_town ? step((storey+1.0)*STOREY,UV2.y-0.45) : 1.0;
	float pane = smoothstep(edge - aa_x, edge + aa_x, cell.x)
		* (1.0 - smoothstep(1.0 - edge - aa_x, 1.0 - edge + aa_x, cell.x))
		* smoothstep(0.30 - aa_y, 0.30 + aa_y, cell.y)
		* (1.0 - smoothstep(0.86 - aa_y, 0.86 + aa_y, cell.y));
	// The ground floor and the roof have none.
	float upper = step(STOREY, above) * whole;
	pane *= upper;
	// Rows blur smoothly into their average shade once a bay is only a few pixels across.
	float blur = smoothstep(0.18, 0.55, max(fw_x, fw_y));
	// A sill, lintel and mullion sit at the face. Behind them the visible
	// area of the pane shrinks with the viewing angle into the reveal.
	float face = clamp(dot(NORMAL,VIEW),0.0,1.0);
	float reveal = mix(0.026,0.11,1.0-face);
	float inner = smoothstep(edge,edge+reveal+aa_x,min(cell.x,1.0-cell.x))
		* smoothstep(0.14,0.24+aa_y,1.0-cell.y);
	float mullion = (1.0-smoothstep(0.011,0.011+aa_x,abs(cell.x-0.5))) * step(0.32,style);
	float sill = (1.0-smoothstep(0.022,0.022+aa_y,abs(cell.y-0.278))) * upper;
	float joint = 1.0-smoothstep(0.01,0.01+aa_y,cell.y);
	pane *= 1.0-mullion;
	float share = mix(pane, mix(0.4,0.24,shuttered) * upper, blur);
	// Subtle ground-contact shading on the lowest few metres of a wall.
	float base_ao = mix(0.82, 1.0, smoothstep(0.0, 4.5, max(above, 0.0)));
	vec3 glass = wall * 0.30 + vec3(0.05, 0.08, 0.12);
	float detail = (1.0-blur)*step(0.0,above);
	float room = hash(vec2(bay+seed_id,storey));
	glass *= mix(1.0, (0.74+0.40*room+0.19*cell.y)*mix(0.44,1.0,inner),detail);
	glass += vec3(0.08,0.11,0.14)*(1.0-face)*(1.0-face);
	wall *= 1.0 + detail*(0.19*sill-0.23*joint-0.32*mullion*upper);
	float shop_glow = 0.0;
	if (old_town && level_up>0.5) {
		// Clay tiles on the lower houses, gravel and paving on the others.
		float pick = picks.y;
		vec2 lie = picks.z>=0.5 ? spot.xz : spot.zx;
		float tile = (1.0-smoothstep(0.10,0.35,fwidth(lie.x)));
		if (pick<0.62 && UV2.y<34.0) {
			wall = mix(vec3(0.36,0.155,0.085),vec3(0.46,0.24,0.145),picks.w);
			wall *= 1.0+0.22*tile*sin(lie.x*20.9)-0.16*tile*step(0.86,fract(lie.y*2.6));
			wall *= 0.90+0.20*hash(floor(lie*vec2(3.3,2.6)))*tile+0.10*(1.0-tile);
		} else {
			wall = mix(vec3(0.40,0.37,0.32),vec3(0.52,0.49,0.43),pick);
			wall *= 1.0-0.13*tile*max(step(0.96,fract(lie.x*0.5)),step(0.96,fract(lie.y*0.5)));
		}
	} else if (old_town && above>0.0) {
		float fine = 1.0-smoothstep(0.03,0.16,fw_y*STOREY);
		// Slatted shutters folded back beside each window.
		if (shuttered*upper>0.0) {
			float side = min(cell.x,1.0-cell.x);
			float leaf = smoothstep(0.125-aa_x,0.125+aa_x,side)*(1.0-smoothstep(edge-0.012-aa_x,edge-0.012+aa_x,side))
				*smoothstep(0.29-aa_y,0.29+aa_y,cell.y)*(1.0-smoothstep(0.87-aa_y,0.87+aa_y,cell.y));
			leaf = mix(leaf,0.19,blur);
			vec3 painted = shutters*(1.0-0.30*fine*step(0.55,fract(above*7.5)));
			wall = mix(wall,painted,leaf);
		}
		// The cornice and its shadow, and a string course over the ground floor.
		float under = UV2.y-above;
		float soft = clamp(fw_y*STOREY,0.02,0.5);
		float cornice = 1.0-smoothstep(0.50-soft,0.50+soft,under);
		float shadow = (1.0-cornice)*(1.0-smoothstep(0.50,0.95+soft,under));
		float course = 1.0-smoothstep(0.13,0.13+soft,abs(above-3.62));
		wall *= 1.0+0.16*cornice-0.34*shadow+0.13*course*(1.0-blur);
		if (above<3.5 && UV2.y>7.0) {
			// Street level in units two bays wide: a shop window under its awning, or a door
			// in coursed stone.
			float unit = floor(UV.x/(2.0*spacing));
			float at = (UV.x/(2.0*spacing)-unit)*2.0*spacing;
			float wide = 2.0*spacing;
			float ax = max(fw_x*spacing,0.02);
			float ay = max(fw_y*STOREY,0.02);
			float trade = hash(vec2(floor(unit*0.5)+seed_id,71.0));
			float middle = abs(at-wide*0.5);
			if (trade<0.62) {
				vec3 cloth = awning_colour(hash(vec2(seed_id+floor(unit*0.5),29.0)));
				float half_wide = wide*0.5-0.28;
				float inside = 1.0-smoothstep(half_wide-ax,half_wide+ax,middle);
				float front = inside*smoothstep(0.5-ay,0.5+ay,above)*(1.0-smoothstep(2.5-ay,2.5+ay,above));
				float frame = (1.0-smoothstep(0.045,0.045+ax,abs(fract(at/wide*3.0)-0.5)*wide/3.0))*(1.0-blur);
				float goods = hash(vec2(floor(at*2.2)+unit*7.0,floor(above*1.6)));
				vec3 show = vec3(0.10,0.095,0.085)*(0.55+0.9*goods*(1.0-blur))+vec3(0.05,0.07,0.09)*(1.0-face);
				float cover = front*(1.0-0.8*frame);
				wall = mix(wall*0.86,show,cover);
				share = max(share,cover*0.75);
				glass = wall;
				float stripe = mix(step(0.5,fract(at*1.35)),0.5,max(blur,step(0.6,trade*1.6)));
				float awning = inside*smoothstep(2.5-ay,2.5+ay,above)*(1.0-smoothstep(3.2-ay,3.2+ay,above));
				vec3 fabric = mix(cloth,vec3(0.66,0.62,0.54),stripe*step(trade,0.375));
				wall = mix(wall,fabric*mix(0.72,1.12,clamp((above-2.5)/0.7,0.0,1.0)),awning);
				glass = wall;
				share *= 1.0-awning;
				shop_glow = cover*step(hash(vec2(unit+seed_id,83.0)),0.75)*(0.55+0.45*goods);
			} else {
				wall *= 1.0-0.18*fine*(1.0-step(0.02,0.3-abs(fract(above/0.6)-0.5)*0.6));
				float door = (1.0-smoothstep(0.62-ax,0.62+ax,middle))*(1.0-smoothstep(2.45-ay,2.45+ay,above));
				float surround = (1.0-smoothstep(0.80-ax,0.80+ax,middle))*(1.0-smoothstep(2.65-ay,2.65+ay,above));
				wall = mix(wall,wall*1.16,surround);
				wall = mix(wall,shutter_colour(trade*1.7-0.9)*(1.0-0.35*(1.0-smoothstep(0.012,0.03,middle))*fine),door);
			}
		}
	}
	if (ultra_detail) {
		float patina = hash(vec2(bay+seed_id,storey));
		wall *= (0.93+0.09*patina)*base_ao;
		if (!night) {
			float fresnel = (1.0-face)*(1.0-face);
			vec3 sky = mix(vec3(0.24,0.33,0.41),vec3(0.70,0.79,0.84),smoothstep(0.0,12.0,above));
			glass = mix(glass*(0.75+0.21*patina),sky,0.065+0.39*fresnel);
		}
	}
	ALBEDO = mix(wall * base_ao, glass, share * 0.9);
	if (wet) ALBEDO *= 0.78;
	ROUGHNESS = above<0.0 ? 0.64 : mix(0.89,0.17,share);
	SPECULAR = mix(0.29,0.78,share);
	if (wet) ROUGHNESS *= 0.7;
	if (night) {
		float seed = hash(vec2(storey, bay) + seed_id);
		float lit = step(0.46, seed);
		float temp_pick = hash(vec2(storey * 1.7 + 3.1, bay * 2.3 + 5.7) + seed_id);
		vec3 warm = glow;
		vec3 cool = vec3(0.76, 0.86, 1.0);
		vec3 amber = vec3(1.0, 0.66, 0.34);
		vec3 tint = temp_pick < 0.58 ? warm : (temp_pick < 0.84 ? cool : amber);
		float level = 0.68 + 0.52 * hash(vec2(bay * 3.1, storey * 1.9) + seed_id);
		// Slight interior vertical gradient so panes read less flat.
		float interior = mix(0.78, 1.10, smoothstep(0.30, 0.86, cell.y));
		float lit_share = mix(pane * lit * level * interior * inner, 0.22 * upper, blur);
		vec3 emit_col = mix(tint, glow, blur * 0.7);
		EMISSION = emit_col * lit_share * 1.28 + vec3(1.0,0.80,0.52)*shop_glow*0.75;
	}
}
