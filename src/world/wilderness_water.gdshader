shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

uniform vec3 water_color : source_color = vec3(0.16, 0.40, 0.52);
uniform float wave_scale = 0.7;
uniform int map_type = 0;
uniform float wave_strength = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	vec3 color = water_color;
	if (map_type == 7) {
		color = vec3(0.55, 0.78, 0.88);
	} else if (map_type == 1) {
		color = vec3(0.42, 0.30, 0.18);
	} else if (map_type == 6) {
		color = vec3(0.35, 0.20, 0.12);
	}
	ALBEDO = color;
	ROUGHNESS = 0.6;
}
