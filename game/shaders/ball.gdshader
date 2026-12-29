shader_type spatial;
render_mode diffuse_burley;
#include "colour.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_tex : filter_linear_mipmap;
varying float up; varying float base;
void vertex() { up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y; base = MODEL_MATRIX[3].y; }
void fragment() {
	vec3 orm = texture(orm_tex, UV).rgb;
	// Turf blocks the sky below the ball and bounces green back up.
	float near = 1.0 - smoothstep(0.11, 1.0, base); float under = smoothstep(0.35, -0.75, up) * mix(0.45, 1.0, near);
	ALBEDO = to_out(to_lin(texture(albedo_tex, UV).rgb) * mix(vec3(1.0), vec3(0.42, 0.52, 0.30), under));
	NORMAL_MAP = texture(normal_tex, UV).rgb; NORMAL_MAP_DEPTH = 1.2;
	AO = orm.r * mix(1.0, 0.38, under); ROUGHNESS = orm.g; SPECULAR = 0.45;
}
