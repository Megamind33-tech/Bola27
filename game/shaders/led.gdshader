shader_type spatial;
render_mode unshaded;
uniform sampler2D ads : source_color, filter_linear_mipmap_anisotropic;
uniform float row = 0.0;
uniform float power = 1.5;
void fragment() { ALBEDO = texture(ads, vec2(UV.x, (row + clamp(UV.y, 0.01, 0.99)) / 6.0)).rgb * power; }
