shader_type spatial;
// UV is in facade metres. The track encodes the roof height in vertex alpha.
uniform bool night = false;
uniform bool wet = false;

void fragment() {
	vec3 wall = COLOR.rgb;
	float height = COLOR.a * 255.0;
	float family = fract(floor(UV2.x*10.0+0.5)*0.1);
	bool bronze = wall.r > wall.b * 1.65;
	bool glass = wall.b > wall.r * 1.12 || bronze;
	vec2 coord = UV / vec2(glass ? 2.7 : 3.3, 3.6);
	vec2 cell = fract(coord);
	vec2 width = fwidth(coord);
	float blur = smoothstep(0.20, 0.65, max(width.x, width.y));
	vec2 border = abs(cell - 0.5);
	vec2 frame = smoothstep(vec2(0.29, 0.21), vec2(0.42, 0.36), border);
	float upper = step(2.8, UV.y);
	float pane = (1.0-frame.x)*(1.0-frame.y);
	float windows = upper * mix(pane, 0.41, blur);
	vec3 stone = glass ? wall * 0.54 : wall;
	ALBEDO = mix(stone, wall*0.23+vec3(0.04,0.07,0.11), windows) * (wet ? 0.78 : 1.0);
	ROUGHNESS = wet ? 0.32 : 0.72;
	if (night && UV.y >= 0.0) {
		// One occupancy hash per room. Distant rows converge to their average.
		float seed = fract(sin(dot(floor(coord)+floor(UV2.x*10.0+0.5),vec2(12.9898,78.233))) * 43758.5453);
		vec3 gold = vec3(1.0,0.68,0.32);
		vec3 ice = vec3(0.48,0.78,1.0);
		vec3 trim = bronze ? gold : (glass ? ice : mix(gold,vec3(1.0,0.26,0.46),step(0.76,family)));
		vec3 light = mix(vec3(1.0,0.86,0.60),ice,step(0.82,seed));
		float lit = mix(pane*step(0.36,seed)*(0.48+seed*0.52),0.25,blur);
		float crown = 1.0-smoothstep(1.0,2.6,height-UV.y);
		float lobby = 1.0-smoothstep(0.35,0.95,abs(UV.y-4.2));
		float band = 1.0-smoothstep(0.14,0.45,abs(mod(UV.y+0.45,14.4)-0.45));
		float pier = 1.0-smoothstep(0.15,0.72,abs(mod(UV.x+0.75,19.8)-0.75));
		float accent = (glass ? band*0.65 : pier*0.48)*(1.0-blur);
		EMISSION = light*lit*upper + trim*(crown*0.88+lobby*0.68+accent)
			+ wall*(0.13+0.19*(1.0-smoothstep(0.0,18.0,UV.y)));
	}
}

