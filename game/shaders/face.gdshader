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
uniform float sweat = 0.36;
uniform vec3 dye = vec3(0.02);
uniform float close = 0.0; // 1 while the strand hair is on
uniform float cropped = 0.0; // 1: fade haircut, photographed hair painted over with skin
uniform sampler2D bare_tex : source_color, filter_linear;
uniform float beard = 0.0; // his own, see scripts/faces.gd
uniform float chin_only = 0.0;
uniform float brows = 1.0;
uniform vec3 iris = vec3(1.0);
uniform vec3 tint = vec3(1.0);
varying float hidden; varying float pore; varying vec3 w; varying float wet; varying float eye;
float blob(vec2 p, vec2 c, vec2 r) { vec2 d = (p - c) / r; return exp(-dot(d, d)); }
void vertex() { hidden = 1.0 - COLOR.a; w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) - vec4(0.0, 0.0, 0.02 * step(COLOR.a, 0.6), 0.0)); }
void fragment() {
	vec2 f = vec2(abs(UV.x - 0.5), UV.y); vec4 hq = texture(hair_tex, UV); vec2 hm = hq.rg; float den = hq.b; float bald = cropped * hq.a; float head = 1.0 - step(0.6, UV.y); eye = 1.0 - smoothstep(0.045, 0.06, distance(UV, vec2(0.262, 0.932)));
	vec3 a = to_lin(texture(albedo_tex, UV).rgb); float hair = smoothstep(0.15, 0.7, den);
	a = mix(a, to_lin(texture(bare_tex, UV).rgb) * (0.86 + 0.24 * texture(skin_tex, UV * 0.7).a), bald);
	// lift what the photo already holds: brows, pores, stubble, against its own local average
	vec3 soft = to_lin(textureLod(albedo_tex, UV, 5.5).rgb); float rel = clamp(dot(a, vec3(0.34)) / max(dot(soft, vec3(0.34)), 0.002), 0.2, 1.6); float brow = blob(f, vec2(0.085, 0.238), vec2(0.055, 0.020)); float dark = 1.0 - smoothstep(0.05, 0.22, dot(soft, vec3(0.34))); // deep skin: camera contrast already works harder on it
	a = mix(a, soft * dot(a, vec3(0.34)) / max(dot(soft, vec3(0.34)), 0.002), 0.75 * dark * head * (1.0 - eye) * (1.0 - bald) * smoothstep(0.03, 0.08, soft.r)); // one even skin colour, no rust-coloured patches
	a *= mix(1.0, 0.80, bald * dark);
	a *= pow(rel, (mix(0.30, -0.10, dark) + 1.1 * brows * brow) * (1.0 - bald) * head * (1.0 - eye));
	a = mix(vec3(dot(a, vec3(0.3, 0.6, 0.1))), a, mix(1.0, 0.84, head));
	float tide = texture(skin_tex, UV * 0.45 + 0.4).a * 0.6 + texture(skin_tex, UV * 1.1 + 0.1).a * 0.4 - 0.5; float flush = blob(f, vec2(0.105, 0.33), vec2(0.05, 0.04)) + 0.8 * blob(f, vec2(0.0, 0.345), vec2(0.03, 0.02)); a *= mix(vec3(1.0), (vec3(1.0) + tide * vec3(0.10, 0.17, 0.19)) * mix(vec3(1.0), vec3(1.0, 0.93, 0.92), flush * (1.0 - dark)), head * (1.0 - eye)); // blood under the skin: uneven, flushed on cheeks and nose
	float skin = (1.0 - max(hair, hm.g * 0.8)) * head * smoothstep(0.004, 0.03, a.r);
	a *= mix(vec3(deep, pow(deep, 1.22), pow(deep, 1.42)), vec3(1.0), eye) * 0.62; a *= 1.0 / (1.0 + 1.5 * a.g); a *= mix(1.0, 0.62, eye);
	float dot_ = texture(skin_tex, UV * 2.4).a; float fine = mix(texture(skin_tex, UV * 5.5).a, texture(skin_tex, UV * 3.7 + 0.3).a, 0.5); float root = smoothstep(0.75 - den * 0.95, 1.35 - den * 0.95, mix(dot_, fine, cropped)) * smoothstep(0.03, 0.2, den); float pale = smoothstep(0.03, 0.12, dye.g); a = mix(a, dye * mix(0.5, 0.9, pale), max(close, cropped) * max(root * mix(0.7, 0.35, pale) * mix(1.0, 0.45, cropped), mix(smoothstep(0.5, 0.95, den), pow(den, 0.62), cropped) * mix(0.9, 0.97, cropped)));
	a *= mix(1.0, (0.35 + 0.9 * dot_) * mix(0.75, 1.0, pale), cropped * smoothstep(0.5, 1.0, den) * (1.0 - close)); // painted strands while the layered ones are off
	float zone = blob(f, vec2(0.0, 0.175), vec2(0.13, 0.045)) + 0.8 * blob(f, vec2(0.0, 0.32), vec2(0.022, 0.05)) + 0.7 * blob(f, vec2(0.0, 0.378), vec2(0.04, 0.012)) + 0.65 * blob(f, vec2(0.10, 0.315), vec2(0.045, 0.035)) + 0.7 * blob(f, vec2(0.165, 0.25), vec2(0.03, 0.08)) + 0.5 * blob(f, vec2(0.0, 0.455), vec2(0.05, 0.02)) + 0.35 * blob(f, vec2(0.12, 0.55), vec2(0.12, 0.05));
	float patchy = texture(skin_tex, UV * 0.55 + 0.2).a * 0.6 + texture(skin_tex, UV * 1.3).a * 0.4; float lips = blob(f, vec2(0.0, 0.408), vec2(0.055, 0.018));
	wet = clamp(zone * (0.35 + 1.0 * smoothstep(0.25, 0.75, patchy)), 0.0, 1.0) * skin * sweat * (1.0 - 0.8 * lips) * (1.0 - 0.6 * dark);
	// hair tone, eyes and beard are his own
	a *= mix(vec3(1.0), tint, smoothstep(0.25, 0.7, den) * (1.0 - cropped) * head); a *= mix(vec3(1.0), iris, eye * (1.0 - smoothstep(0.013, 0.019, distance(UV, vec2(0.262, 0.932)))));
	float whisk = texture(skin_tex, UV * 6.3 + 0.13).a * 0.5 + texture(skin_tex, UV * 14.0).a * 0.5; float ragged = (texture(skin_tex, UV * 2.1 + 0.6).a - 0.5) * 0.030 + (whisk - 0.5) * 0.030; vec2 g = vec2(f.x + ragged * 0.7, f.y + ragged);
	float up = mix(0.432, 0.352, smoothstep(0.060, 0.185, g.x)); float low = mix(0.505, 0.462, smoothstep(0.05, 0.20, g.x));
	float bush = smoothstep(up - 0.020, up + 0.030, g.y) * (1.0 - smoothstep(low - 0.040, low + 0.020, g.y)) * (1.0 - smoothstep(0.165, 0.198, g.x)); bush *= mix(1.0, 1.0 - smoothstep(0.030, 0.085, g.x), chin_only);
	bush = max(bush, 0.95 * blob(g, vec2(0.022, 0.381), vec2(0.030, 0.0095))); bush = max(bush, 0.90 * blob(g, vec2(0.052, 0.388), vec2(0.020, 0.013))); bush = max(bush, 0.85 * blob(g, vec2(0.069, 0.415), vec2(0.013, 0.026)));
	bush *= (1.0 - smoothstep(0.25, 0.75, blob(f, vec2(0.0, 0.407), vec2(0.062, 0.018)))) * beard; vec3 grey = min(dye, vec3(0.055)); float fair_ = smoothstep(0.03, 0.12, dye.g);
	bush *= (0.30 + 0.70 * smoothstep(0.36, 0.66, whisk)) * mix(0.92, 0.62, fair_) * mix(0.85, 1.0, dark); a = mix(a, mix(grey * tint, vec3(0.13, 0.075, 0.035), fair_) * (0.45 + 1.0 * whisk), clamp(bush, 0.0, 0.93) * head); wet *= 1.0 - 0.8 * bush; skin *= 1.0 - 0.8 * bush;
	vec4 d = texture(skin_tex, UV * 3.2); vec4 d2 = texture(skin_tex, UV * 9.0 + 0.37); float near = clamp(1.0 - length(fwidth(UV)) * 110.0, 0.0, 1.0);
	pore = mix(0.7, smoothstep(0.42, 0.72, d.a * 0.5 + d2.a * 0.5) * 1.6, near); a *= mix(1.0, 0.86 + 0.28 * d2.a, 0.8 * near * skin);
	float drop = d.b * smoothstep(0.20, 0.45, wet) * near; vec2 slope = (d.xy - 0.5) * mix(0.34, 1.9, drop) + (d2.xy - 0.5) * 0.38 * (1.0 - d2.b);
	vec3 n = texture(normal_tex, UV).xyz; n.xy = mix(n.xy, vec2(0.5), max(eye, bald)); n.xy -= slope * skin * near * vec2(1.0, -1.0); NORMAL_MAP = n; NORMAL_MAP_DEPTH = 1.15;
	if (!FRONT_FACING) { a *= 0.3; NORMAL = -NORMAL; }
	ALBEDO = to_out(a * mix(1.0, 0.90, wet) * mix(0.42, 1.0, sunlit(w))); ROUGHNESS = mix(mix(1.0, 0.68, skin), 0.12, eye); SPECULAR = max(0.22 * skin * (1.0 - 0.5 * lips) * mix(0.55, 1.25, dot_), eye * 0.5);
	AO = 0.95;
	EMISSION = vec3(0.55, 0.58, 0.60) * eye * smoothstep(0.978, 0.992, dot(normalize(NORMAL), normalize(vec3(-0.28, 0.34, 0.90)))); // floodlight reflected in the eye
}
float lobe(float nh, float r) { float e = 2.0 / pow(r, 4.0); return pow(nh, e) * (e + 2.0) / 8.0; }
void light() {
	float nl = dot(NORMAL, LIGHT); vec3 wrap = clamp((vec3(nl) + vec3(0.62, 0.56, 0.54)) / vec3(1.62, 1.56, 1.54), 0.0, 1.0); float at = mix(1.0, ATTENUATION, smoothstep(-0.1, 0.5, nl) * 0.36); // light bounces up off the grass and through skin, so shade on a face is never a stain
	DIFFUSE_LIGHT += wrap * wrap * 0.70 * at / PI * LIGHT_COLOR;
	vec3 h = normalize(VIEW + LIGHT); float nh = max(dot(NORMAL, h), 0.0); float fr = pow(1.0 - max(dot(VIEW, h), 0.0), 5.0); float s = lobe(nh, max(ROUGHNESS, 0.16)) * (0.035 + 0.6 * fr) * SPECULAR_AMOUNT * 1.6;
	s += wet * (lobe(nh, 0.42) * 0.016 + lobe(nh, 0.26) * 0.055 * pore) * (1.0 + 12.0 * fr);
	SPECULAR_LIGHT += s * clamp(nl * 3.0, 0.0, 1.0) * max(nl, 0.15) * at / PI * LIGHT_COLOR;
}
