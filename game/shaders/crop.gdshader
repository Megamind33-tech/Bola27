// Short hair as layered shells: each layer keeps only the strands that reach its height, so the outline is soft and fuzzy.
shader_type spatial;
render_mode cull_back, specular_disabled, blend_mix, depth_draw_never;
#include "colour.gdshaderinc"
#include "sunshade.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D hair_tex : filter_linear;
uniform sampler2D skin_tex : filter_linear_mipmap, repeat_enable;
uniform float layer = 0.5; // 0 scalp to 1 tips
uniform float reach = 0.010; // metres
uniform float curl = 0.0;
uniform float fading = 0.0; // 1: the painted scalp carries the fade, layers only start above it
uniform vec3 dye = vec3(0.02);
varying vec3 w;
// 0.12 keeps combed-over tips just clear of the skin at the hairline.
void vertex() { float l = textureLod(hair_tex, UV, 0.0).r; VERTEX += NORMAL * (reach * layer * l + 0.0012 * layer); w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// where this strand is rooted: straight hair is combed forward and down, curls wander
	vec4 drift = texture(skin_tex, UV * 0.9 + 0.13); float s = UV.x - 0.5; float clump = texture(skin_tex, UV * mix(0.5, 0.6, curl)).a;
	vec2 comb = vec2(clamp(s * 5.0, -1.0, 1.0) * 0.010 + (clump - 0.5) * 0.004, 0.015) * pow(layer, 1.4) * (1.0 - curl) + (vec2(clump, drift.a) - 0.5) * 0.016 * curl * layer;
	vec2 root = UV - comb; vec3 hm = texture(hair_tex, root).rgb;
	hm.b = mix(hm.b, smoothstep(0.38, 1.0, hm.b), step(0.004, reach) * fading); float strand = texture(skin_tex, root * mix(2.4, 1.9, curl)).a; float keep = mix(strand, strand * 0.72 + clump * 0.28, curl * 0.8);
	float need = 0.12 + layer * 0.72 + 0.80 * (1.0 - smoothstep(0.0, 0.85, hm.b)) + 3.0 * max(layer - hm.r * 1.6 - 0.22, 0.0); float cover = clamp((keep - need) / max(fwidth(keep) * 1.5, 0.16) + 0.5, 0.0, 1.0) * smoothstep(0.02, 0.06, hm.b);
	if (cover < 0.02) discard;
	ALPHA = cover * mix(1.0, 0.75, layer) * mix(0.10, 1.0, smoothstep(0.15, 0.95, hm.b)); // blended innermost first (render_priority), after the background blur, so tips stay soft
	vec3 photo = to_lin(texture(albedo_tex, root).rgb); float shade = clamp(dot(photo, vec3(0.34)) / max(dot(dye, vec3(0.34)), 0.002), 0.45, 1.5);
	vec3 a = dye * mix(1.0, shade, 0.5 * smoothstep(0.5, 1.0, hm.b)); a = mix(vec3(dot(a, vec3(0.3, 0.6, 0.1))), a, 0.75); a = max(a, vec3(0.0085, 0.007, 0.0065)); // black hair still catches light
	ALBEDO = to_out(a * mix(0.35, 0.95, layer) * (0.55 + 0.75 * strand) * mix(0.42, 1.0, sunlit(w))); ROUGHNESS = 1.0; SPECULAR = 0.0;
}
// Hair has a soft sheen across the strands rather than a hard glint.
void light() {
	float d = clamp(dot(NORMAL, LIGHT) * 0.75 + 0.25, 0.0, 1.0); float at = mix(1.0, ATTENUATION, 0.8) / PI; DIFFUSE_LIGHT += d * at * LIGHT_COLOR;
	float nh = max(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0); SPECULAR_LIGHT += pow(nh, 6.0) * 0.030 * (0.3 + layer) * d * at * LIGHT_COLOR;
}
