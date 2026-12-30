shader_type spatial;
render_mode unshaded;
#include "colour.gdshaderinc"
uniform sampler2D ads : source_color, filter_linear_mipmap_anisotropic;
uniform float power = 1.5;
void fragment() { ALBEDO = to_out(to_lin(texture(ads, vec2(UV.x / 8.0 + TIME * 0.06, clamp(UV.y, 0.02, 0.98))).rgb) * power); }
