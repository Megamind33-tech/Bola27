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
uniform sampler2D cloth_tex : filter_linear_mipmap_anisotropic, repeat_enable; // RG crease slope, B crease height, A mottling
uniform sampler2D skin_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float seed = 0.0;
uniform float beat = 0.0; // stride 0..1
uniform float flow = 0.0; // 0 standing, 1 sprinting
varying vec3 w; varying float ao; varying float loose; varying float skin_; varying float hidden;
void vertex() {
	ao = COLOR.r; loose = COLOR.g;
	float t = beat * 6.2832; float ripple = sin(t * 2.0 + VERTEX.y * 17.0 + UV.x * 21.0) * 0.6 + sin(t * 2.0 - UV.y * 38.0 + seed * 9.0) * 0.4;
	VERTEX += NORMAL * loose * loose * ripple * mix(0.001, 0.011, flow); // loose cloth beats with the stride
	hidden = 1.0 - COLOR.a;
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) - vec4(0.0, 0.0, 0.05 * hidden, 0.0)); // skin carried on under the cloth stays behind it
}
void fragment() {
	vec3 a = to_lin(texture(albedo_tex, UV).rgb); vec2 m = texture(mask_tex, UV).rg; skin_ = m.r; float cloth = (1.0 - m.r) * (1.0 - m.g);
	vec2 p = 1.0 - (UV * 2048.0 - vec2(876.0, 405.0)) / vec2(304.0, 456.0); vec2 i = step(vec2(0.0), p) * step(p, vec2(1.0));
	a = mix(a, to_lin(mark_colour) * (0.55 + 0.45 * ao), texture(mark_tex, clamp(p, 0.0, 1.0)).r * i.x * i.y);
	// creases run down and in from the shoulders and gather at the waist; they shift with every step
	float half_ = UV.x < 0.5 ? 1.0 : -1.0; vec2 at = vec2((UV.x - 0.5) * half_, UV.y) + vec2(half_ * 0.17 + seed, seed * 1.7); float swing = sin(beat * 6.2832) * 0.035 * flow * half_;
	mat2 r1 = mat2(vec2(0.86, 0.50), vec2(-0.50, 0.86)); mat2 r2 = mat2(vec2(0.94, -0.34), vec2(0.34, 0.94));
	vec4 c1 = texture(cloth_tex, r1 * at * 1.25 + vec2(swing, 0.0)); vec4 c2 = texture(cloth_tex, r2 * at * 1.9 + vec2(0.31, swing));
	vec2 fold = (transpose(r1) * (c1.xy - 0.5) + transpose(r2) * (c2.xy - 0.5) * 0.7) * vec2(half_, 1.0); float fh = c1.b * 0.6 + c2.b * 0.4; float much = cloth * (0.40 + 0.55 * loose); float far = clamp(length(fwidth(UV)) * 260.0, 0.0, 1.0);
	vec2 grain = UV * 620.0; float near = clamp(1.0 - length(fwidth(grain)) * 1.1, 0.0, 1.0); float knit = sin(grain.x * 3.1416) * sin(grain.y * 3.1416); knit = knit * knit;
	// cloth: dyed yarn is never pure, never glossy, and is darker down in the creases
	float grey = dot(a, vec3(0.3, 0.6, 0.1)); vec3 yarn = mix(vec3(grey), a, 0.88) * 0.70 + 0.006; yarn *= mix(1.0, 0.74 + 0.44 * fh, much * mix(0.8, 0.5, far)) * (0.93 + 0.14 * c2.a) * mix(1.0, 0.80 + 0.30 * knit, near);
	// skin: blood under it is uneven, redder at knees and elbows, with pores that break up any shine
	vec4 pore = texture(skin_tex, UV * 9.0); float blotch = texture(cloth_tex, UV * 2.3 + seed).a - 0.5; float fine = texture(skin_tex, UV * 26.0).a;
	vec3 flesh = a * tone * 0.60; flesh *= 1.0 / (1.0 + 1.5 * flesh.g); flesh *= (vec3(1.0) + blotch * vec3(0.12, 0.22, 0.25)) * (0.86 + 0.28 * fine);
	vec3 shoe = a * 0.86 * to_lin(boot) * 1.25; a = mix(mix(yarn, flesh, m.r), shoe, m.g);
	vec3 n = texture(normal_tex, UV).xyz; n.xy = clamp(n.xy + (n.xy - 0.5) * cloth * 0.45 + fold * much * mix(0.50, 0.26, far) * vec2(1.0, -1.0) + (pore.xy - 0.5) * 0.30 * m.r * vec2(1.0, -1.0), 0.0, 1.0); NORMAL_MAP = n; NORMAL_MAP_DEPTH = 1.15;
	float k = mix(0.38, 1.0, ao); if (!FRONT_FACING) { k *= 0.35; NORMAL = -NORMAL; }
	ALBEDO = to_out(a * k * mix(0.42, 1.0, sunlit(w))); ROUGHNESS = mix(1.0, mix(0.72, 0.36, m.g), max(m.r, m.g)); SPECULAR = mix(0.0, mix(0.10 + 0.34 * fine, 0.40, m.g), max(m.r, m.g)) * ao; AO = ao * mix(0.62, 0.95, m.r);
}
void light() {
	float nl = dot(NORMAL, LIGHT); float wrap = mix(0.42, 0.17, skin_); /* cloth lets light through and round */ float at = mix(1.0, ATTENUATION, smoothstep(-0.05, 0.4, nl) * mix(0.72, 0.85, skin_));
	vec3 d = clamp((vec3(nl) + mix(vec3(wrap), vec3(0.20, 0.15, 0.13), skin_)) / (1.0 + wrap), 0.0, 1.0) * at;
	float fuzz = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0) * (1.0 - step(0.01, SPECULAR_AMOUNT)) * 0.35; // light caught in the nap at the edge of the cloth
	DIFFUSE_LIGHT += mix(1.0, 0.80, skin_) * d * (1.0 + fuzz) / PI * LIGHT_COLOR;
	vec3 h = normalize(VIEW + LIGHT); float e = 2.0 / pow(ROUGHNESS, 4.0); SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), e) * (e + 2.0) / 8.0 * 0.04 * max(nl, 0.0) * at / PI * LIGHT_COLOR * SPECULAR_AMOUNT * 2.0;
}
