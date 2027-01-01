// A printed picture on a wall, in the light its corners get.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D team : source_color, filter_linear_mipmap, repeat_enable; uniform float gain = 1.0;
void fragment() { ALBEDO = texture(team, UV).rgb * COLOR.rgb; }
