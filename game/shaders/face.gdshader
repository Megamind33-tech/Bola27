// Head: photographed skin and hair, pores, and match sweat: a wet film with droplets on brow, nose, lip and cheeks.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "colour.gdshaderinc"
#include "sunshade.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D hair_tex : filter_linear_mipmap;
uniform sampler2D skin_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float deep = 1.0;
uniform float sweat = 0.7;
uniform float cropped = 0.0; // 1: hidden painted locks under short hair
varying vec3 w; varying float wet; varying float eye;
float blob(vec2 p, vec2 c, vec2 r) { vec2 d = (p - c) / r; return exp(-dot(d, d)); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 f = vec2(abs(UV.x - 0.5), UV.y); vec2 hm = texture(hair_tex, UV).rg; float head = 1.0 - step(0.6, UV.y); eye = 1.0 - smoothstep(0.045, 0.06, distance(UV, vec2(0.262, 0.932)));
	vec3 a = to_lin(texture(albedo_tex, UV).rgb); float hair = clamp(hm.r * 4.0, 0.0, 1.0);
	float skin = (1.0 - max(hair, hm.g * 0.8)) * head * smoothstep(0.004, 0.03, a.r);
	a *= deep * 0.62; a *= 1.0 / (1.0 + 0.9 * a.g); a = mix(a, vec3(0.009, 0.007, 0.006), cropped * hair); a *= mix(1.0, 0.62, eye);
	float zone = blob(f, vec2(0.0, 0.175), vec2(0.13, 0.045)) + 0.8 * blob(f, vec2(0.0, 0.32), vec2(0.022, 0.05)) + 0.7 * blob(f, vec2(0.0, 0.378), vec2(0.04, 0.012)) + 0.65 * blob(f, vec2(0.10, 0.315), vec2(0.045, 0.035)) + 0.7 * blob(f, vec2(0.165, 0.25), vec2(0.03, 0.08)) + 0.5 * blob(f, vec2(0.0, 0.455), vec2(0.05, 0.02)) + 0.35 * blob(f, vec2(0.12, 0.55), vec2(0.12, 0.05));
	wet = clamp(zone, 0.0, 1.0) * skin * sweat;
	vec4 d = texture(skin_tex, UV * 3.2); vec4 d2 = texture(skin_tex, UV * 9.0 + 0.37); float near = clamp(1.0 - length(fwidth(UV)) * 110.0, 0.0, 1.0);
	float drop = d.b * smoothstep(0.30, 0.55, wet) * near; vec2 slope = (d.xy - 0.5) * mix(0.16, 1.9, drop) + (d2.xy - 0.5) * 0.16 * (1.0 - d2.b);
	vec3 n = texture(normal_tex, UV).xyz; n.xy = mix(n.xy, vec2(0.5), eye); n.xy -= slope * skin * near * vec2(1.0, -1.0); NORMAL_MAP = n; NORMAL_MAP_DEPTH = 1.15;
	if (!FRONT_FACING) { a *= 0.3; NORMAL = -NORMAL; }
	ALBEDO = to_out(a * mix(1.0, 0.90, wet) * mix(0.42, 1.0, sunlit(w))); ROUGHNESS = mix(mix(1.0, 0.50, skin), 0.12, eye); SPECULAR = max(0.45 * skin, eye * 0.5);
}
float lobe(float nh, float r) { float e = 2.0 / pow(r, 4.0); return pow(nh, e) * (e + 2.0) / 8.0; }
void light() {
	float nl = dot(NORMAL, LIGHT); vec3 wrap = clamp((vec3(nl) + vec3(0.30, 0.12, 0.08)) / vec3(1.30, 1.12, 1.08), 0.0, 1.0); float at = mix(1.0, ATTENUATION, smoothstep(-0.1, 0.3, nl));
	DIFFUSE_LIGHT += wrap * at / PI * LIGHT_COLOR;
	vec3 h = normalize(VIEW + LIGHT); float nh = max(dot(NORMAL, h), 0.0); float fr = pow(1.0 - max(dot(VIEW, h), 0.0), 5.0); float s = lobe(nh, max(ROUGHNESS, 0.16)) * (0.035 + 0.6 * fr) * SPECULAR_AMOUNT * 1.6;
	s += wet * (lobe(nh, 0.36) * 0.05 + lobe(nh, 0.24) * 0.05) * (1.0 + 12.0 * fr);
	SPECULAR_LIGHT += s * clamp(nl * 3.0, 0.0, 1.0) * max(nl, 0.15) * at / PI * LIGHT_COLOR;
}
