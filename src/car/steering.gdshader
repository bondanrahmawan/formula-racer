shader_type spatial;
uniform float turn;
uniform vec3 telemetry = vec3(1.0,0.0,0.0);
uniform vec3 trim : source_color = vec3(1.0,0.28,0.04);
varying vec2 panel;

void vertex() {
	panel = vec2(-VERTEX.x,VERTEX.y-0.019)/vec2(0.135,0.077)+0.5;
	// Hands rotate with the rim while the sleeve ends stay by the seat.
	float a = turn*smoothstep(-0.17,-0.075,VERTEX.z);
	mat2 spin = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
	VERTEX.xy = spin*VERTEX.xy;
	NORMAL.xy = spin*NORMAL.xy;
}

// Seven segments, clockwise from the top, then the middle.
const int masks[10] = int[10](63,6,91,79,102,109,125,7,127,111);
float digit(vec2 p, int n) {
	int mask = masks[clamp(n,0,9)];
	vec2 q = abs(p);
	float dist = 1.0;
	if ((mask & 1)!=0) dist = min(dist,max(q.x-0.34,abs(p.y-0.88)));
	if ((mask & 8)!=0) dist = min(dist,max(q.x-0.34,abs(p.y+0.88)));
	if ((mask & 64)!=0) dist = min(dist,max(q.x-0.34,q.y));
	int side = p.x>0.0 ? (p.y>0.0 ? 2 : 4) : (p.y>0.0 ? 32 : 16);
	if ((mask & side)!=0) dist = min(dist,max(abs(q.x-0.41),abs(q.y-0.44)-0.32));
	return 1.0-smoothstep(0.065,0.15,dist);
}

void fragment() {
	if (COLOR.a<0.25) {
		vec2 p = panel;
		vec3 lit = vec3(0.012,0.034,0.052);
		if (p.y>0.80) {
			float led = p.x*15.0;
			vec3 hue = led<5.0 ? vec3(0.05,1.0,0.35) : (led<10.0 ? vec3(1.0,0.16,0.04) : vec3(0.24,0.54,1.0));
			float on = step(5800.0+floor(led)*250.0,telemetry.z);
			lit += hue*(0.16+on)*step(abs(fract(led)-0.5),0.40)*step(abs(p.y-0.90),0.062);
		} else if (p.x<0.35) {
			lit += vec3(0.07,0.15,0.18);
			lit += vec3(0.35,1.0,0.87)*digit((p-vec2(0.175,0.398))/vec2(0.235,0.31),int(telemetry.x));
		} else if (p.y>0.30) {
			int speed = int(telemetry.y);
			int place = clamp(int((p.x-0.39)/0.197),0,2);
			int value = speed/(place==0 ? 100 : (place==1 ? 10 : 1));
			if (value>0 || place==2) lit += vec3(0.95)*digit((p-vec2(0.49+float(place)*0.197,0.54))/vec2(0.154,0.19),value%10);
		} else {
			float revs = (p.x-0.4)/0.56;
			if (revs>=0.0 && revs<=1.0 && abs(p.y-0.15)<0.055)
				lit += mix(vec3(0.12,0.17,0.21),vec3(1.0,0.61,0.08),step(revs,telemetry.z/9800.0));
		}
		ALBEDO = vec3(0.0);
		EMISSION = lit;
		ROUGHNESS = 0.85;
		SPECULAR = 0.0;
	} else {
		vec3 cloth = COLOR.rgb;
		if (COLOR.a<0.75) cloth = trim;
		ALBEDO = OUTPUT_IS_SRGB ? cloth : pow(cloth,vec3(2.2));
		ROUGHNESS = 0.78;
		SPECULAR = 0.23;
	}
}
