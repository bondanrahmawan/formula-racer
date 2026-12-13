shader_type spatial;
// A static amber face aimed at the Koval approach. Use the sphere normal
// directly, avoiding angular coordinates and time-dependent panel detail.
uniform bool night = false;
uniform bool wet = false;
varying vec3 local;
void vertex() {
	local = NORMAL;
}
void fragment() {
	vec2 p = vec2(abs(dot(local.xz,vec2(0.89,-0.456))),local.y-0.21);
	float eye = length((p-vec2(0.31,0.14))*vec2(1.0,0.56));
	float smile = abs(p.y+0.40-0.85*p.x*p.x);
	float ink = min(smoothstep(0.094,0.108,eye),max(smoothstep(0.033,0.046,smile),smoothstep(0.49,0.51,p.x)));
	vec3 show = mix(vec3(0.045,0.024,0.08),vec3(1.0,0.62+0.26*local.y,0.045),ink);
	ALBEDO = vec3(wet ? 0.09 : 0.13);
	ROUGHNESS = wet ? 0.35 : 0.6;
	EMISSION = show * (night ? 1.08 : 0.44);
}
