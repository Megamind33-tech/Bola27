// Head: photographed skin and hair in one texture. Dark, unsaturated texels are hair and stay matt.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "colour.gdshaderinc"
#include "sunshade.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : filter_linear_mipmap_anisotropic, hint_normal;
uniform float deep = 1.0;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 a = to_lin(texture(albedo_tex, UV).rgb) * deep * 0.74; a *= 1.0 / (1.0 + 0.9 * a.g); float skin = smoothstep(0.03, 0.10, a.r - a.b);
	NORMAL_MAP = texture(normal_tex, UV).xyz; NORMAL_MAP_DEPTH = 1.1; if (!FRONT_FACING) { a *= 0.3; NORMAL = -NORMAL; }
	ALBEDO = to_out(a * mix(0.42, 1.0, sunlit(w))); ROUGHNESS = mix(1.0, 0.47, skin); SPECULAR = 0.42 * skin;
}
void light() {
	float nl = dot(NORMAL, LIGHT); vec3 wrap = clamp((vec3(nl) + vec3(0.30, 0.12, 0.08)) / vec3(1.30, 1.12, 1.08), 0.0, 1.0); float at = mix(1.0, ATTENUATION, smoothstep(-0.1, 0.3, nl));
	DIFFUSE_LIGHT += wrap * at / PI * LIGHT_COLOR;
	vec3 h = normalize(VIEW + LIGHT); float e = 2.0 / pow(ROUGHNESS, 4.0); SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), e) * (e + 2.0) / 8.0 * 0.05 * max(nl, 0.0) * at / PI * LIGHT_COLOR * SPECULAR_AMOUNT * 2.0;
}
