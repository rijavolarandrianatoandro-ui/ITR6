shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform vec3 grass_color : source_color = vec3(0.30, 0.54, 0.22);
uniform vec3 moss_color : source_color = vec3(0.22, 0.44, 0.18);
uniform vec3 soil_color : source_color = vec3(0.48, 0.36, 0.22);
uniform vec3 rock_color : source_color = vec3(0.52, 0.52, 0.48);
uniform float noise_scale = 0.18;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Normale facettée par face pour un rendu low-poly.
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float slope = 1.0 - clamp(world_n.y, 0.0, 1.0);
	float h = world_pos.y;
	float patch = hash(floor(world_pos.xz * noise_scale));
	vec3 base = mix(grass_color, moss_color, step(0.5, patch));
	base = mix(base, soil_color, smoothstep(0.10, 0.32, slope) * 0.55);
	base = mix(base, rock_color, smoothstep(0.32, 0.72, slope));
	base = mix(base, soil_color, smoothstep(-2.0, 0.2, -h) * 0.35);
	float facet = hash(floor(world_pos.xz * 0.55 + world_n.xz * 1.7));
	base *= 0.92 + facet * 0.16;
	ALBEDO = base;
	ROUGHNESS = 1.0;
}
