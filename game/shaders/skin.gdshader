// Skin: soft wrapped light with a warm edge where light fades, pores, light sweat. No subsurface pass needed.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "colour.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : filter_linear_mipmap_anisotropic;
uniform vec3 tone = vec3(1.0);
uniform float sweat = 0.35;
varying float ao; varying float scalp;
void vertex() { ao = COLOR.r; scalp = COLOR.g; }
void fragment() {
	vec3 a = to_lin(texture(albedo_tex, UV).rgb) * tone;
	a = mix(a, a * vec3(0.20, 0.17, 0.16), scalp * 0.85);
	a = mix(a, vec3(0.012, 0.009, 0.008), smoothstep(0.25, 0.6, scalp) * smoothstep(20.0, 26.0, -VERTEX.z)); // hair shells are dropped far away
	NORMAL_MAP = texture(normal_tex, UV).xyz; NORMAL_MAP_DEPTH = 0.7;
	float k = mix(0.42, 1.0, ao);
	ALBEDO = to_out(a * mix(vec3(k * 0.92, k * 0.80, k * 0.76), vec3(1.0), ao));
	ROUGHNESS = mix(mix(0.56, 0.40, sweat), 0.85, scalp); SPECULAR = 0.42 * ao;
	AO = ao;
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	vec3 wrap = clamp((vec3(nl) + vec3(0.34, 0.13, 0.08)) / vec3(1.34, 1.13, 1.08), 0.0, 1.0);
	float at = ATTENUATION / PI;
	DIFFUSE_LIGHT += wrap * wrap * (vec3(3.0) - 2.0 * wrap) * 0.35 * at * LIGHT_COLOR + wrap * 0.65 * at * LIGHT_COLOR;
	vec3 h = normalize(VIEW + LIGHT); float nh = max(dot(NORMAL, h), 0.0); float vh = max(dot(VIEW, h), 0.0);
	float f = 0.028 + 0.972 * pow(1.0 - vh, 5.0); float e1 = 2.0 / pow(ROUGHNESS, 4.0); float e2 = e1 * 6.0;
	float s = pow(nh, e1) * (e1 + 2.0) / 8.0 * 0.7 + pow(nh, e2) * (e2 + 2.0) / 8.0 * 0.25;
	SPECULAR_LIGHT += s * f * max(nl, 0.0) * at * LIGHT_COLOR * SPECULAR_AMOUNT * 2.4;
}
