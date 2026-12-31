shader_type spatial;
varying vec3 local;
uniform bool joined = false;

void vertex() {
	local = joined ? CUSTOM0.xyz : VERTEX;
}

void fragment() {
	vec2 uv = vec2(local.x + local.z*0.67,local.y + local.z*0.43)*245.0;
	float fade = 1.0-smoothstep(0.24,0.91,max(fwidth(uv.x),fwidth(uv.y)));
	float weave = 0.0;
	if (fade > 0.001) {
		float tow = mod(floor(uv.x)+floor(uv.y),4.0);
		float fibre = cos((tow<2.0 ? uv.x : uv.y)*6.28318);
		weave = (fibre*0.014 + (tow<2.0 ? 0.012 : -0.012))*fade;
	}
	vec3 resin = vec3(0.145,0.163,0.18)+weave;
	ALBEDO = OUTPUT_IS_SRGB ? resin : pow(resin,vec3(2.2));
	ROUGHNESS = 0.43-weave*2.0;
	SPECULAR = 0.36;
}
