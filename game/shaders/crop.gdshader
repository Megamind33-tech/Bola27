// Short hair as layered shells: each layer keeps only the strands that reach its height, so the outline is soft and fuzzy.
shader_type spatial;
render_mode cull_back, specular_disabled;
#include "colour.gdshaderinc"
#include "sunshade.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D hair_tex : filter_linear;
uniform sampler2D skin_tex : filter_linear_mipmap, repeat_enable;
uniform float layer = 0.5; // 0 scalp to 1 tips
uniform float reach = 0.010; // metres
uniform float curl = 0.0;
uniform vec3 dye = vec3(0.0); // 0: colour from the photo
varying vec3 w;
void vertex() { float l = textureLod(hair_tex, UV, 0.0).r; VERTEX += NORMAL * reach * layer * l; w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 hm = texture(hair_tex, UV).rg; vec2 bend = (texture(skin_tex, UV * 1.7).ba - 0.5) * 0.012 * curl * layer + vec2(0.0, 0.006) * layer * (1.0 - curl);
	float strand = texture(skin_tex, (UV + bend) * mix(2.6, 1.9, curl)).a; float clump = texture(skin_tex, UV * mix(0.9, 0.55, curl) + bend).a;
	float keep = mix(strand, strand * 0.72 + clump * 0.28, curl); if (hm.r < 0.05 + layer * 0.10 || keep < 0.18 + layer * 0.70 + 0.45 * (1.0 - smoothstep(0.05, 0.40, hm.r))) discard;
	vec3 a = to_lin(texture(albedo_tex, UV + bend).rgb); a = mix(vec3(dot(a, vec3(0.3, 0.6, 0.1))), a, 0.6) * 0.55; a = mix(a, dye, step(0.0001, dye.r)); ALBEDO = to_out(a * (0.30 + 1.0 * layer * layer) * (0.6 + 0.6 * strand) * mix(0.42, 1.0, sunlit(w))); ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() { float d = clamp(dot(NORMAL, LIGHT) * 0.75 + 0.25, 0.0, 1.0); DIFFUSE_LIGHT += d * mix(1.0, ATTENUATION, 0.8) / PI * LIGHT_COLOR; }
