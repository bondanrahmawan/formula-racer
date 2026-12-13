shader_type spatial;
uniform bool night = false;
uniform bool wet = false;
void fragment() {
	float rib = smoothstep(0.44,0.49,abs(fract(UV.x*16.0)-0.5));
	float belt = 1.0-smoothstep(0.018,0.03,abs(abs(UV.y-0.5)-0.12));
	vec3 paint = mix(vec3(0.07,0.25,0.88),vec3(0.96,0.17,0.29),step(0.5,fract(UV.x*8.0)));
	paint = mix(paint,vec3(1.0,0.78,0.31),max(rib,belt));
	ALBEDO = paint;
	ROUGHNESS = wet ? 0.3 : 0.65;
	EMISSION = paint * (night ? 0.92 : 0.0);
}
