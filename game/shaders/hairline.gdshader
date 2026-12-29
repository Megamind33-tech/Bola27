shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_draw_never;
#include "colour.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 colour : source_color = vec3(0.06, 0.045, 0.04);
void fragment() { vec4 t = texture(albedo_tex, UV); ALBEDO = to_out(to_lin(colour)); ALPHA = t.a * 0.92; }
