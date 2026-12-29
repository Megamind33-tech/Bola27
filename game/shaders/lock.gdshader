// Loose hair cards.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "colour.gdshaderinc"
#include "sunshade.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec4 t = texture(albedo_tex, UV); ALBEDO = to_out(min(to_lin(t.rgb), vec3(0.03, 0.026, 0.024)) * mix(0.42, 1.0, sunlit(w))); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.35; ROUGHNESS = 1.0; SPECULAR = 0.0; }
