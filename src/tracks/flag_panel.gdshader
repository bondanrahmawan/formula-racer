shader_type spatial;
render_mode shadows_disabled;

// The LED marshal light panels. Every panel shares this material; the instance colour's red
// channel holds where it stands, as a share of the lap, so only the panels before a hazard
// show yellow while the rest of the lap stays green.
uniform vec4 lap_color : source_color = vec4(0.094, 0.784, 0.322, 1.0);
uniform float lap_energy = 0.9;
uniform vec4 zone_color : source_color = vec4(1.0, 0.816, 0.094, 1.0);
uniform float zone_energy = 2.2;
uniform int zone_count = 0;
// Each zone: where it starts and how far it runs, as shares of the lap.
uniform vec2 zones[8];
varying float in_zone;

void vertex() {
	in_zone = 0.0;
	for (int i = 0; i < zone_count; i++) {
		if (fract(COLOR.r - zones[i].x + 1.0) <= zones[i].y) in_zone = 1.0;
	}
}

void fragment() {
	bool yellow = in_zone > 0.5;
	vec3 shown = yellow ? zone_color.rgb : lap_color.rgb;
	ALBEDO = shown;
	EMISSION = shown * (yellow ? zone_energy : lap_energy);
	ROUGHNESS = 0.25;
}
