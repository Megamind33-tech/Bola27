shader_type spatial;
render_mode specular_schlick_ggx;
#include "colour.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
void fragment() { ALBEDO = to_out(to_lin(texture(albedo_tex, UV).rgb) * 0.62); ROUGHNESS = 0.06; SPECULAR = 0.55; }
