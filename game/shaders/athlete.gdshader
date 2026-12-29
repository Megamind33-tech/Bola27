// Body in one draw: skin, printed kit and boots share one photographed texture. mask: R skin, G boot.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "colour.gdshaderinc"
#include "sunshade.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D mask_tex : filter_linear_mipmap;
uniform sampler2D mark_tex : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform vec3 mark_colour = vec3(1.0);
uniform vec3 tone = vec3(1.0);
uniform vec3 boot = vec3(1.0);
varying vec3 w; varying float ao;
void vertex() { ao = COLOR.r; w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 a = to_lin(texture(albedo_tex, UV).rgb); vec2 m = texture(mask_tex, UV).rg;
	vec2 p = 1.0 - (UV * 2048.0 - vec2(876.0, 405.0)) / vec2(304.0, 456.0); vec2 i = step(vec2(0.0), p) * step(p, vec2(1.0));
	a = mix(a, to_lin(mark_colour) * (0.55 + 0.45 * ao), texture(mark_tex, clamp(p, 0.0, 1.0)).r * i.x * i.y);
	a *= mix(vec3(0.86), tone * 0.74, m.r); a *= mix(1.0, 1.0 / (1.0 + 0.9 * a.g), m.r); a *= mix(vec3(1.0), to_lin(boot) * 1.25, m.g);
	NORMAL_MAP = texture(normal_tex, UV).xyz; NORMAL_MAP_DEPTH = 1.15;
	float k = mix(0.38, 1.0, ao); if (!FRONT_FACING) { k *= 0.35; NORMAL = -NORMAL; }
	ALBEDO = to_out(a * k * mix(0.42, 1.0, sunlit(w))); ROUGHNESS = mix(0.80, mix(0.52, 0.34, m.g), max(m.r, m.g)); SPECULAR = mix(0.22, 0.42, max(m.r, m.g)) * ao; AO = ao;
}
void light() {
	float nl = dot(NORMAL, LIGHT); float d = clamp(nl * 0.86 + 0.14, 0.0, 1.0) * mix(1.0, ATTENUATION, smoothstep(0.0, 0.35, nl));
	DIFFUSE_LIGHT += d / PI * LIGHT_COLOR;
	vec3 h = normalize(VIEW + LIGHT); float e = 2.0 / pow(ROUGHNESS, 4.0); SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), e) * (e + 2.0) / 8.0 * 0.04 * max(nl, 0.0) * ATTENUATION / PI * LIGHT_COLOR * SPECULAR_AMOUNT * 2.0;
}
