shader_type spatial;

uniform vec4 stripe : source_color;
uniform float glow = 0.0;
uniform vec4 carbon : source_color = vec4(0.109804, 0.133333, 0.156863, 1.0);
uniform vec4 alloy : source_color = vec4(0.603922, 0.639216, 0.678431, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.415686, 0.121569, 1.0);

void fragment() {
	bool disc = UV.x < 0.5;
	bool metal = !disc && UV.x < 1.5;
	ALBEDO = disc ? carbon.rgb : (metal ? alloy.rgb : stripe.rgb);
	METALLIC = metal ? 0.72 : 0.0;
	ROUGHNESS = metal ? 0.28 : 1.0;
	EMISSION = disc ? hot.rgb * glow : vec3(0.0);
}
